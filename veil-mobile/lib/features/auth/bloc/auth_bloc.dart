// Veil Auth BLoC

import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../repository/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc({required AuthRepository repository})
      : _authRepository = repository,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthSessionRestored>(_onSessionRestored);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthForgotPasswordRequested>(_onForgotPasswordRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async => _restoreSession(emit);

  Future<void> _onSessionRestored(
    AuthSessionRestored event,
    Emitter<AuthState> emit,
  ) async => _restoreSession(emit);

  Future<void> _restoreSession(Emitter<AuthState> emit) async {
    emit(const AuthLoading(message: 'Checking session...'));
    try {
      // Refresh first so a near-expired token doesn't immediately fail on
      // the next API call. Tolerates transient failures (offline boot).
      await _authRepository.refreshSessionIfPossible();

      final session = await _authRepository.getStoredSession();
      if (session != null) {
        emit(AuthAuthenticated(
          userId:    session.userId,
          username:  session.username,
          publicKey: session.publicKey,
        ));
      } else {
        emit(const AuthUnauthenticated());
      }
    } on AuthException catch (e) {
      // Token genuinely invalid (revoked, password changed) → log out cleanly.
      developer.log(
        'Session restore: auth invalid, signing out',
        name: 'AuthBloc', error: e,
      );
      emit(const AuthUnauthenticated());
    } catch (e, st) {
      // Storage / network blip → don't force re-login; keep the user signed in
      // if we already have a cached session, otherwise show an error.
      developer.log(
        'Session restore failed (transient)',
        name: 'AuthBloc', error: e, stackTrace: st,
      );
      try {
        final cached = await _authRepository.getStoredSession();
        if (cached != null) {
          emit(AuthAuthenticated(
            userId:    cached.userId,
            username:  cached.username,
            publicKey: cached.publicKey,
          ));
          return;
        }
      } catch (_) {/* fall through to unauth */}
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Signing in...'));
    try {
      final result = await _authRepository.login(event.identifier, event.password);
      emit(AuthAuthenticated(
        userId:    result.userId,
        username:  result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      final message = _extractError(e);
      emit(AuthError(message));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthKeyGenerating('generating'));
    await Future.delayed(const Duration(milliseconds: 800)); // Visual feedback

    emit(const AuthKeyGenerating('uploading'));
    try {
      final result = await _authRepository.register(
        event.username,
        event.email,
        event.password,
      );
      emit(AuthAuthenticated(
        userId:    result.userId,
        username:  result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      final message = _extractError(e);
      emit(AuthError(message));
    } catch (e) {
      final message = e.toString();
      if (message.contains('Account created. Check your email')) {
        emit(AuthEmailConfirmationPending(email: event.email));
      } else {
        emit(AuthError(_extractGenericAuthError(e)));
      }
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Signing in with Google...'));
    try {
      final result = await _authRepository.googleSignIn();
      if (result == null) {
        // User cancelled — go back to unauthenticated without error
        emit(const AuthUnauthenticated());
        return;
      }
      emit(AuthAuthenticated(
        userId:    result.userId,
        username:  result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onForgotPasswordRequested(
    AuthForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Sending reset link...'));
    try {
      await _authRepository.forgotPassword(event.email);
      emit(AuthPasswordResetSent(email: event.email));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  String _extractError(DioException e) {
    try {
      final data = e.response?.data;
      if (data is Map && data['error'] != null) return data['error'] as String;
    } catch (_) {}
    if (e.type == DioExceptionType.connectionTimeout) return 'Connection timed out';
    if (e.type == DioExceptionType.connectionError) return 'Could not reach Veil server';
    return 'Authentication failed';
  }

  String _extractSupabaseError(AuthException e) {
    final code = e.code ?? '';
    final status = e.statusCode;
    final message = e.message.toLowerCase();

    if (code == 'over_email_send_rate_limit' || status == '429') {
      return 'Too many attempts. Please wait about a minute and try again.';
    }

    if (code == 'email_address_invalid') {
      return 'Invalid account format. Please update the app and try again.';
    }

    if (code == 'email_not_confirmed') {
      return 'Check your email, confirm your account, then sign in.';
    }

    if (code == 'user_already_exists' || message.contains('already registered')) {
      return 'Account already exists. Please sign in instead.';
    }

    if (message.contains('invalid login credentials')) {
      return 'Invalid username/email or password.';
    }

    return e.message;
  }

  String _extractGenericAuthError(Object e) {
    final message = e.toString();

    if (message.contains('Account created. Check your email')) {
      return 'Account created. Check your email, confirm, then sign in.';
    }

    return message;
  }
}
