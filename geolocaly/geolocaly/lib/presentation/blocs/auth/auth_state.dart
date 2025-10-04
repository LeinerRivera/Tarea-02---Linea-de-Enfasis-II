import 'package:equatable/equatable.dart';
import '../../../domain/entities/user_entity.dart';

/// Estados del AuthBloc
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial - Verificando autenticación
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Estado de carga - Procesando operación de auth
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Estado autenticado - Usuario logueado exitosamente
class AuthAuthenticated extends AuthState {
  final UserEntity user;

  const AuthAuthenticated(this.user);

  @override
  List<Object?> get props => [user];

  @override
  String toString() => 'AuthAuthenticated(user: ${user.name})';
}

/// Estado no autenticado - Usuario no logueado
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Estado de error - Error en operación de auth
class AuthError extends AuthState {
  final String message;
  final String? errorCode;

  const AuthError({required this.message, this.errorCode});

  @override
  List<Object?> get props => [message, errorCode];

  @override
  String toString() => 'AuthError(message: $message, code: $errorCode)';
}
