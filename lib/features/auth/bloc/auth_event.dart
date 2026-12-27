part of 'auth_bloc.dart';

@immutable
sealed class AuthEvent {}

class AuthCheckRequested extends AuthEvent {}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested({required this.email, required this.password});
}

class SignupRequested extends AuthEvent {
  final String email;
  final String password;
  final DateTime dateOfBirth;

  SignupRequested({
    required this.email,
    required this.password,
    required this.dateOfBirth,
  });
}

class OnboardingCompleted extends AuthEvent {}

class SessionExpired extends AuthEvent {}

class LogoutRequested extends AuthEvent {}

class AuthErrorCleared extends AuthEvent {}
