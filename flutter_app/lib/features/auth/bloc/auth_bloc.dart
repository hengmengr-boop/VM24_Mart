import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/auth_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._authService, Stream<void> unauthorized) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthSignupRequested>(_onSignup);
    on<AuthUserUpdated>((e, emit) => emit(state.copyWith(user: e.user)));
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onExpired);

    _unauthorizedSub = unauthorized.listen((_) => add(const AuthSessionExpired()));
  }

  final AuthService _authService;
  late final StreamSubscription<void> _unauthorizedSub;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final user = await _authService.restoreSession();
      emit(user == null
          ? const AuthState(status: AuthStatus.unauthenticated)
          : AuthState(status: AuthStatus.authenticated, user: user));
    } catch (_) {
      emit(const AuthState(status: AuthStatus.unauthenticated));
    }
  }

  Future<void> _onLogin(AuthLoginRequested e, Emitter<AuthState> emit) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final user = await _authService.login(email: e.email, password: e.password, asAdmin: e.asAdmin, token: e.token);

      // Strict Role Verification against backend response
      if (e.asAdmin && !user.isAdmin) {
        await _authService.logout();
        emit(state.copyWith(
          isSubmitting: false,
          error: 'This account does not have Admin privileges. Please sign in as a Customer.',
        ));
        return;
      }
      if (!e.asAdmin && user.isAdmin) {
        await _authService.logout();
        emit(state.copyWith(
          isSubmitting: false,
          error: 'This is a store admin account. Please sign in using the Admin tab.',
        ));
        return;
      }

      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } on ApiException catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(isSubmitting: false, error: 'Something went wrong. Please try again.'));
    }
  }

  Future<void> _onSignup(AuthSignupRequested e, Emitter<AuthState> emit) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final user = await _authService.signup(name: e.name, email: e.email, password: e.password, phone: e.phone);
      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } on ApiException catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(isSubmitting: false, error: 'Something went wrong. Please try again.'));
    }
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _authService.logout();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void _onExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    if (state.status != AuthStatus.authenticated) return;
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
      error: 'Your session has expired. Please log in again.',
    ));
  }

  @override
  Future<void> close() {
    _unauthorizedSub.cancel();
    return super.close();
  }
}
