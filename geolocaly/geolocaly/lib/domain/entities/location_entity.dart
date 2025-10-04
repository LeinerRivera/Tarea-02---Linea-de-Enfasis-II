import 'dart:math' as math;
import 'package:equatable/equatable.dart';

/// Entidad que representa una ubicación geográfica
class LocationEntity extends Equatable {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double? accuracy;
  final double? altitude;
  final double? speed;
  final double? heading;
  final bool
  pendingSync; // Indica si la ubicación debe sincronizarse con el backend

  const LocationEntity({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracy,
    this.altitude,
    this.speed,
    this.heading,
    this.pendingSync = false,
  });

  /// Crea una copia de la ubicación con campos actualizados
  LocationEntity copyWith({
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    double? accuracy,
    double? altitude,
    double? speed,
    double? heading,
    bool? pendingSync,
  }) {
    return LocationEntity(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      accuracy: accuracy ?? this.accuracy,
      altitude: altitude ?? this.altitude,
      speed: speed ?? this.speed,
      heading: heading ?? this.heading,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  /// Convierte las coordenadas a formato de cadena legible
  String get coordinatesString =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  /// Calcula la distancia a otra ubicación (fórmula de Haversine simplificada)
  double distanceTo(LocationEntity other) {
    const double earthRadius = 6371000; // Radio de la Tierra en metros

    final double latDelta = (other.latitude - latitude) * (3.14159 / 180);
    final double lonDelta = (other.longitude - longitude) * (3.14159 / 180);

    final double a =
        (latDelta / 2) * (latDelta / 2) +
        (lonDelta / 2) *
            (lonDelta / 2) *
            math.cos(latitude * 3.14159 / 180) *
            math.cos(other.latitude * 3.14159 / 180);

    final double c = 2 * math.asin(math.sqrt(a));

    return earthRadius * c;
  }

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    timestamp,
    accuracy,
    altitude,
    speed,
    heading,
    pendingSync,
  ];

  @override
  String toString() {
    return 'LocationEntity(lat: $latitude, lng: $longitude, timestamp: $timestamp, accuracy: $accuracy)';
  }
}
