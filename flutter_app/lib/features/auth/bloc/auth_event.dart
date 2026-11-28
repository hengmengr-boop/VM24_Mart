part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password, this.asAdmin = false, this.token});
  final String email;
  final String password;
  final bool asAdmin;
  final String? token;
  @override
  List<Object?> get props => [email, password, asAdmin, token];
}

class AuthSignupRequested extends AuthEvent {
  const AuthSignupRequested({required this.name, required this.email, required this.password, this.phone});
  final String name;
  final String email;
  final String password;
  final String? phone;
  @override
  List<Object?> get props => [name, email, password, phone];
}

class AuthUserUpdated extends AuthEvent {
  const AuthUserUpdated(this.user);
  final UserModel user;
  @override
  List<Object?> get props => [user];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
