part of 'auth_bloc.dart';

@immutable
sealed class AuthState {}

final class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthSubmitting extends AuthState {}

class AuthAuthenticated extends AuthState {
  final AuthUser user;

  bool get needsOnboarding => !user.profileComplete;

  AuthAuthenticated({required this.user});
}

class AuthUnauthenticated extends AuthState {
  final String? message;

  AuthUnauthenticated({this.message});
}

class InvalidCredentials extends AuthState {
  final String message;

  InvalidCredentials({required this.message});
}

class AuthError extends AuthState {
  final String message;

  AuthError({required this.message});
}
