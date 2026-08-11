// Veil Auth BLoC

import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../repository/auth_repository.dart'
    show AuthRepository, AuthOtpPendingSignal;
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
    on<AuthOtpVerifyRequested>(_onOtpVerifyRequested);
    on<AuthPasswordUpdateRequested>(_onPasswordUpdateRequested);
    on<AuthDeleteAccountRequested>(_onDeleteAccountRequested);
    on<AuthRecoveryLinkOpened>(_onRecoveryLinkOpened);
    on<AuthUsernameUpdated>(_onUsernameUpdated);
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async =>
      _restoreSession(emit);

  Future<void> _onSessionRestored(
    AuthSessionRestored event,
    Emitter<AuthState> emit,
  ) async =>
      _restoreSession(emit);

  Future<void> _restoreSession(Emitter<AuthState> emit) async {
    emit(const AuthLoading(message: 'Checking session...'));
    try {
      await _authRepository.refreshSessionIfPossible();

      final session = await _authRepository.getStoredSession();
      if (session != null) {
        emit(AuthAuthenticated(
          userId: session.userId,
          username: session.username,
          publicKey: session.publicKey,
        ));
      } else {
        emit(const AuthUnauthenticated());
      }
    } on AuthException catch (e) {
      developer.log(
        'Session restore: auth invalid, signing out',
        name: 'AuthBloc',
        error: e,
      );
      emit(const AuthUnauthenticated());
    } catch (e, st) {
      developer.log(
        'Session restore failed (transient)',
        name: 'AuthBloc',
        error: e,
        stackTrace: st,
      );
      try {
        final cached = await _authRepository.getStoredSession();
        if (cached != null) {
          emit(AuthAuthenticated(
            userId: cached.userId,
            username: cached.username,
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
      final result =
          await _authRepository.login(event.identifier, event.password);
      emit(AuthAuthenticated(
        userId: result.userId,
        username: result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      emit(AuthError(_extractError(e)));
    } catch (e) {
      emit(AuthError(_extractGenericAuthError(e)));
    }
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Emit a single loading state — key generation and profile upload both
    // happen inside register(); no artificial delay needed.
    emit(const AuthKeyGenerating('uploading'));
    try {
      final result = await _authRepository.register(
        event.username,
        event.email,
        event.password,
      );
      emit(AuthAuthenticated(
        userId: result.userId,
        username: result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      emit(AuthError(_extractError(e)));
    } on AuthOtpPendingSignal catch (signal) {
      emit(AuthOtpPending(email: signal.email, otpType: 'signup'));
    } catch (e) {
      emit(AuthError(_extractGenericAuthError(e)));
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
      // googleSignIn() opens the system browser and always returns null.
      // The session is delivered asynchronously via the deep link handler
      // in VeilApp, which fires AuthCheckRequested — that will restore the
      // session and emit AuthAuthenticated. We intentionally stay in
      // AuthLoading here so the login screen doesn't flash an error.
      await _authRepository.googleSignIn();
      // Do NOT emit AuthUnauthenticated — the deep link will handle it.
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
    emit(const AuthLoading(message: 'Sending reset code...'));
    try {
      await _authRepository.forgotPassword(event.email);
      emit(AuthOtpPending(email: event.email, otpType: 'recovery'));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(_extractGenericAuthError(e)));
    }
  }

  Future<void> _onRecoveryLinkOpened(
    AuthRecoveryLinkOpened event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthPasswordUpdateRequired());
  }

  Future<void> _onOtpVerifyRequested(
    AuthOtpVerifyRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Verifying code...'));
    try {
      final result = await _authRepository.verifyOtp(
        email: event.email,
        token: event.token,
        otpType: event.otpType,
      );

      if (event.otpType == 'recovery') {
        // Session is live, but user must set a new password.
        emit(const AuthPasswordUpdateRequired());
      } else {
        // signup path — result is non-null
        emit(AuthAuthenticated(
          userId: result!.userId,
          username: result.username,
          publicKey: result.publicKey,
        ));
      }
    } on AuthException catch (e) {
      emit(AuthOtpPending(
          email: event.email,
          otpType: event.otpType,
          error: _extractSupabaseError(e)));
    } catch (e) {
      emit(AuthOtpPending(
          email: event.email,
          otpType: event.otpType,
          error: e.toString()));
    }
  }

  Future<void> _onPasswordUpdateRequested(
    AuthPasswordUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Updating password...'));
    try {
      final result =
          await _authRepository.updatePasswordAfterReset(event.newPassword);
      emit(AuthAuthenticated(
        userId: result.userId,
        username: result.username,
        publicKey: result.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onDeleteAccountRequested(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Deleting account...'));
    try {
      await _authRepository.deleteAccount();
      emit(const AuthUnauthenticated());
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> _onUsernameUpdated(
    AuthUsernameUpdated event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final res = await _authRepository.updateUsername(event.newUsername);
      emit(AuthAuthenticated(
        userId: res.userId,
        username: res.username,
        publicKey: res.publicKey,
      ));
    } on AuthException catch (e) {
      emit(AuthError(_extractSupabaseError(e)));
    } catch (e) {
      emit(AuthError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  String _extractError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'No internet connection.';
      case DioExceptionType.connectionError:
        return 'No internet connection.';
      default:
        break;
    }
    try {
      final data = e.response?.data;
      if (data is Map && data['error'] != null) return data['error'] as String;
    } catch (_) {}
    return 'Something went wrong. Try again.';
  }

  String _extractSupabaseError(AuthException e) {
    final code = e.code ?? '';
    final status = e.statusCode ?? '';
    final msg = e.message.toLowerCase();

    // Network / reachability
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('fetch')) {
      return 'No internet connection.';
    }

    // Rate limit
    if (code == 'over_email_send_rate_limit' || status == '429') {
      return 'Too many attempts. Wait a minute and try again.';
    }

    // OTP
    if (code == 'otp_expired') return 'Code expired. Request a new one.';
    if (code == 'otp_invalid' ||
        msg.contains('invalid otp') ||
        msg.contains('token has expired')) {
      return 'Incorrect code. Try again.';
    }

    // Email / account
    if (code == 'email_not_confirmed') {
      return 'Check your email for the 6-digit code.';
    }
    if (code == 'email_address_invalid') {
      return 'Invalid email address.';
    }
    if (code == 'user_already_exists' || msg.contains('already registered')) {
      return 'An account with this email already exists.';
    }

    // Credentials
    if (msg.contains('invalid login credentials') ||
        code == 'invalid_credentials') {
      return 'Wrong email or password.';
    }
    if (msg.contains('user not found') || code == 'user_not_found') {
      return 'No account found. Sign up first.';
    }

    // Password
    if (msg.contains('password should be at least')) {
      return 'Password must be at least 8 characters.';
    }
    if (msg.contains('weak password')) return 'Password is too weak.';

    // Session
    if (code == 'session_not_found' || msg.contains('session')) {
      return 'Session expired. Sign in again.';
    }

    // Fallback — strip technical prefix if present
    final clean = e.message
        .replaceFirst(RegExp(r'^AuthException:?\s*', caseSensitive: false), '');
    return clean.isNotEmpty ? clean : 'Something went wrong. Try again.';
  }

  String _extractGenericAuthError(Object e) {
    final raw = e
        .toString()
        .replaceFirst(RegExp(r'^Exception:\s*'), '')
        .replaceFirst(RegExp(r'^AuthException:\s*'), '');

    if (raw.contains('AuthOtpPendingSignal')) return '';
    if (raw.contains('SocketException') || raw.contains('Failed host lookup')) {
      return 'No internet connection.';
    }
    if (raw.contains('TimeoutException')) {
      return 'Request timed out. Try again.';
    }
    if (raw.contains('Account created') || raw.contains('Check your email')) {
      return '';
    }

    // If it's still a dart internal string, show generic
    if (raw.startsWith('Instance of') || raw.contains('dart:')) {
      return 'Something went wrong. Try again.';
    }

    return raw.isNotEmpty ? raw : 'Something went wrong. Try again.';
  }
}
