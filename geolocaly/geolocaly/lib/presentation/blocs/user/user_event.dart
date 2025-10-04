import 'package:equatable/equatable.dart';

/// Eventos del UserBloc
abstract class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object> get props => [];
}

/// Evento para cargar perfil de usuario
class LoadUserProfile extends UserEvent {
  const LoadUserProfile();
}

/// Evento para actualizar perfil de usuario
class UpdateUserProfile extends UserEvent {
  final String name;
  final String email;
  final String phone;

  const UpdateUserProfile({
    required this.name,
    required this.email,
    required this.phone,
  });

  @override
  List<Object> get props => [name, email, phone];
}

/// Evento para refrescar perfil de usuario
class RefreshUserProfile extends UserEvent {
  const RefreshUserProfile();
}
