// Veil Auth BLoC — States

import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  final String? message;
  const AuthLoading({this.message});
  @override
  List<Object?> get props => [message];
}

class AuthAuthenticated extends AuthState {
  final String userId;
  final String username;
  final String publicKey;
  const AuthAuthenticated({
    required this.userId,
    required this.username,
    required this.publicKey,
  });
  @override
  List<Object?> get props => [userId, username, publicKey];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  final String message;
  // Unique per-emission so BlocListener fires even when the message is identical.
  final int _ts;
  AuthError(this.message) : _ts = DateTime.now().microsecondsSinceEpoch;
  @override
  List<Object?> get props => [message, _ts];
}

class AuthKeyGenerating extends AuthState {
  final String step; // 'generating' | 'uploading' | 'done'
  const AuthKeyGenerating(this.step);
  @override
  List<Object?> get props => [step];
}

/// OTP code was sent — show the OTP input screen.
/// [otpType] is either 'signup' or 'recovery'.
class AuthOtpPending extends AuthState {
  final String email;
  final String otpType;
  final String? error;
  final int _ts;
  AuthOtpPending({required this.email, required this.otpType, this.error}) : _ts = DateTime.now().microsecondsSinceEpoch;
  @override
  List<Object?> get props => [email, otpType, error, _ts];
}

/// Recovery OTP verified — user must now set a new password.
class AuthPasswordUpdateRequired extends AuthState {
  const AuthPasswordUpdateRequired();
}
