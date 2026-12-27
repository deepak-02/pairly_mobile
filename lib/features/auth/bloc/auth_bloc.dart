import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../auth_repository.dart';
import '../models/auth_user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;
  bool _logoutInProgress = false;

  AuthBloc({required this._repository}) : super(AuthInitial()) {
    // ── Auth Check ────────────────────────────────────────────────────────────
    on<AuthCheckRequested>((event, emit) async {
      try {
        emit(AuthLoading());
        final user = await _repository.restoreSession();
        if (user == null) {
          emit(AuthUnauthenticated());
        } else {
          _logoutInProgress = false;
          emit(AuthAuthenticated(user: user));
        }
      } on AppFailure catch (failure) {
        emit(AuthUnauthenticated(message: failure.message));
      } catch (e) {
        debugPrint('Auth check failed (${e.runtimeType})');
        emit(AuthUnauthenticated());
      }
    });

    // ── Login ─────────────────────────────────────────────────────────────────
    on<LoginRequested>((event, emit) async {
      if (state is AuthSubmitting) return;
      try {
        emit(AuthSubmitting());
        final user = await _repository.signIn(
          email: event.email,
          password: event.password,
        );
        _logoutInProgress = false;
        emit(AuthAuthenticated(user: user));
      } on AppFailure catch (failure) {
        if (failure.statusCode == 401 ||
            failure.code == 'INVALID_CREDENTIALS') {
          emit(InvalidCredentials(message: failure.message));
        } else {
          emit(AuthError(message: failure.message));
        }
      } catch (e) {
        debugPrint('Login failed (${e.runtimeType})');
        emit(AuthError(message: AppFailure.server().message));
      }
    });

    // ── Signup ────────────────────────────────────────────────────────────────
    on<SignupRequested>((event, emit) async {
      if (state is AuthSubmitting) return;
      try {
        emit(AuthSubmitting());
        final user = await _repository.signUp(
          email: event.email,
          password: event.password,
          dateOfBirth: event.dateOfBirth,
        );
        _logoutInProgress = false;
        emit(AuthAuthenticated(user: user));
      } on AppFailure catch (failure) {
        emit(AuthError(message: failure.message));
      } catch (e) {
        debugPrint('Signup failed (${e.runtimeType})');
        emit(AuthError(message: AppFailure.server().message));
      }
    });

    // ── Onboarding Completed ──────────────────────────────────────────────────
    on<OnboardingCompleted>((event, emit) async {
      try {
        final updated = await _repository.markProfileComplete();
        emit(AuthAuthenticated(user: updated));
      } on AppFailure catch (failure) {
        emit(AuthUnauthenticated(message: failure.message));
      } catch (e) {
        debugPrint('Onboarding completion failed (${e.runtimeType})');
        emit(AuthUnauthenticated(message: AppFailure.server().message));
      }
    });

    // ── Session Expired ───────────────────────────────────────────────────────
    on<SessionExpired>((event, emit) async {
      if (_logoutInProgress || state is AuthUnauthenticated) return;
      _logoutInProgress = true;
      try {
        await _repository.signOut();
      } catch (_) {}
      emit(AuthUnauthenticated(message: AppFailure.unauthorized().message));
    });

    // ── Logout ────────────────────────────────────────────────────────────────
    on<LogoutRequested>((event, emit) async {
      if (_logoutInProgress) return;
      _logoutInProgress = true;
      try {
        await _repository.signOut();
      } catch (_) {
        // Ignore network errors during logout so local session always clears.
      } finally {
        emit(AuthUnauthenticated());
      }
    });

    // ── Clear Error ───────────────────────────────────────────────────────────
    on<AuthErrorCleared>((event, emit) {
      if (state is AuthError ||
          state is InvalidCredentials ||
          (state is AuthUnauthenticated &&
              (state as AuthUnauthenticated).message != null)) {
        emit(AuthUnauthenticated());
      }
    });
  }
}
