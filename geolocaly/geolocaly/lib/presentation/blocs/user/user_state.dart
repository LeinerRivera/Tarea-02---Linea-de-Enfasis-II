import 'package:equatable/equatable.dart';
import '../../../domain/entities/user_entity.dart';

/// Estados del UserBloc
abstract class UserState extends Equatable {
  const UserState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial
class UserInitial extends UserState {
  const UserInitial();
}

/// Estado de carga
class UserLoading extends UserState {
  const UserLoading();
}

/// Estado con datos de usuario cargados
class UserLoaded extends UserState {
  final UserEntity user;

  const UserLoaded(this.user);

  @override
  List<Object?> get props => [user];

  @override
  String toString() => 'UserLoaded(user: ${user.name})';
}

/// Estado de error
class UserError extends UserState {
  final String message;
  final String? errorCode;

  const UserError({required this.message, this.errorCode});

  @override
  List<Object?> get props => [message, errorCode];

  @override
  String toString() => 'UserError(message: $message, code: $errorCode)';
}
