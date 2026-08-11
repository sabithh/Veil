// Veil Auth BLoC — Events

import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthSessionRestored extends AuthEvent {
  const AuthSessionRestored();
}

class AuthLoginRequested extends AuthEvent {
  final String identifier;
  final String password;
  const AuthLoginRequested({required this.identifier, required this.password});
  @override
  // Password intentionally excluded from equality props to avoid accidental
  // logging or comparison of sensitive credentials.
  List<Object?> get props => [identifier];
}

class AuthRegisterRequested extends AuthEvent {
  final String username;
  final String email;
  final String password;
  const AuthRegisterRequested({
    required this.username,
    required this.email,
    required this.password,
  });
  @override
  List<Object?> get props => [username, email];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthForgotPasswordRequested extends AuthEvent {
  final String email;
  const AuthForgotPasswordRequested({required this.email});
  @override
  List<Object?> get props => [email];
}

class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

/// User submitted the 6-digit OTP code.
class AuthOtpVerifyRequested extends AuthEvent {
  final String email;
  final String token;
  final String otpType; // 'signup' | 'recovery'
  const AuthOtpVerifyRequested({
    required this.email,
    required this.token,
    required this.otpType,
  });
  @override
  List<Object?> get props => [email, token, otpType];
}

/// User set a new password after recovery OTP was verified.
class AuthPasswordUpdateRequested extends AuthEvent {
  final String newPassword;
  const AuthPasswordUpdateRequested({required this.newPassword});
  @override
  // newPassword intentionally excluded from props: passwords must never be
  // compared or surfaced via Equatable's toString/debug output.
  List<Object?> get props => [];
}

class AuthDeleteAccountRequested extends AuthEvent {
  const AuthDeleteAccountRequested();
}

/// Fired by VeilApp when a password-reset deep link (type=recovery) is opened.
/// Session is already live from getSessionFromUrl(); just emit the update screen.
class AuthRecoveryLinkOpened extends AuthEvent {
  const AuthRecoveryLinkOpened();
}

class AuthUsernameUpdated extends AuthEvent {
  final String newUsername;
  const AuthUsernameUpdated(this.newUsername);
  @override
  List<Object?> get props => [newUsername];
}
