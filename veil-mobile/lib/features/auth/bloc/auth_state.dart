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
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

class AuthKeyGenerating extends AuthState {
  final String step; // 'generating' | 'uploading' | 'done'
  const AuthKeyGenerating(this.step);
  @override
  List<Object?> get props => [step];
}

class AuthEmailConfirmationPending extends AuthState {
  final String email;
  const AuthEmailConfirmationPending({required this.email});
  @override
  List<Object?> get props => [email];
}

class AuthPasswordResetSent extends AuthState {
  final String email;
  const AuthPasswordResetSent({required this.email});
  @override
  List<Object?> get props => [email];
}
