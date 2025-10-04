import 'package:equatable/equatable.dart';
import 'location_entity.dart';

/// Entidad que representa un usuario en el dominio
class UserEntity extends Equatable {
  final String id;
  final String name;
  final String email;
  final String phone;
  final LocationEntity? currentLocation;

  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.currentLocation,
  });

  /// Crea una copia del usuario con campos actualizados
  UserEntity copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    LocationEntity? currentLocation,
  }) {
    return UserEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      currentLocation: currentLocation ?? this.currentLocation,
    );
  }

  @override
  List<Object?> get props => [id, name, email, phone, currentLocation];

  @override
  String toString() {
    return 'UserEntity(id: $id, name: $name, email: $email, phone: $phone, currentLocation: $currentLocation)';
  }
}
