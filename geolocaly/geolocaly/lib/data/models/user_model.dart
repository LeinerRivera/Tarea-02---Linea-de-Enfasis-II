import '../../domain/entities/user_entity.dart';
import '../../domain/entities/location_entity.dart';
import 'location_model.dart';

/// Modelo de datos para Usuario (capa de datos)
class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    super.currentLocation,
  });

  /// Crea UserModel desde JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    try {
      return UserModel(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String? ?? '',
        currentLocation:
            json['location'] != null
                ? LocationModel.fromJson(
                  json['location'] as Map<String, dynamic>,
                )
                : null,
      );
    } catch (e) {
      print('Error creating UserModel from JSON: $e');
      print('JSON data: $json');
      rethrow;
    }
  }

  /// Convierte UserModel a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'location':
          currentLocation != null
              ? LocationModel.fromEntity(currentLocation!).toJson()
              : null,
    };
  }

  /// Crea UserModel desde UserEntity
  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      phone: entity.phone,
      currentLocation: entity.currentLocation,
    );
  }

  /// Convierte a UserEntity
  UserEntity toEntity() {
    return UserEntity(
      id: id,
      name: name,
      email: email,
      phone: phone,
      currentLocation: currentLocation,
    );
  }

  /// Crea una copia con campos actualizados
  @override
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    LocationEntity? currentLocation,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      currentLocation: currentLocation ?? this.currentLocation,
    );
  }
}
