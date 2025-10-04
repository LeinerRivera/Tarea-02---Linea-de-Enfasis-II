import 'package:equatable/equatable.dart';

/// Eventos del AuthBloc
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

/// Evento para verificar el estado de autenticación al iniciar la app
class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();
}

/// Evento para solicitar login
class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({required this.email, required this.password});

  @override
  List<Object> get props => [email, password];
}

/// Evento para solicitar registro
class RegisterRequested extends AuthEvent {
  final String name;
  final String email;
  final String phone;
  final String password;

  const RegisterRequested({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });

  @override
  List<Object> get props => [name, email, phone, password];
}

/// Evento para solicitar logout
class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}
