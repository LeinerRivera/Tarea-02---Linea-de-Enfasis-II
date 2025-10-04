import 'package:equatable/equatable.dart';
import '../../../domain/entities/location_entity.dart';

/// Estados del LocationCubit
abstract class LocationState extends Equatable {
  const LocationState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial - Sin tracking activo
class LocationInitial extends LocationState {
  const LocationInitial();
}

/// Estado de carga - Obteniendo ubicación inicial
class LocationLoading extends LocationState {
  const LocationLoading();
}

/// Estado de tracking activo - Recibiendo actualizaciones de ubicación
class LocationTracking extends LocationState {
  final LocationEntity currentLocation;
  final List<LocationEntity> locationHistory;

  const LocationTracking({
    required this.currentLocation,
    required this.locationHistory,
  });

  @override
  List<Object?> get props => [currentLocation, locationHistory];

  @override
  String toString() =>
      'LocationTracking(lat: ${currentLocation.latitude}, lng: ${currentLocation.longitude})';
}

/// Estado detenido - Tracking desactivado
class LocationStopped extends LocationState {
  final LocationEntity? lastKnownLocation;

  const LocationStopped({this.lastKnownLocation});

  @override
  List<Object?> get props => [lastKnownLocation];
}

/// Estado de error - Problemas con permisos o GPS
class LocationError extends LocationState {
  final String message;
  final String? errorCode;

  const LocationError({required this.message, this.errorCode});

  @override
  List<Object?> get props => [message, errorCode];

  @override
  String toString() => 'LocationError(message: $message, code: $errorCode)';
}
