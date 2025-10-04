import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/location_entity.dart';
import '../../domain/repositories/location_repository.dart';
import 'notification_service.dart';

/// Servicio para manejo de geolocalización en tiempo real
class LocationService {
  final LocationRepository _locationRepository;
  final NotificationService _notificationService;

  StreamSubscription<Position>? _positionSubscription;
  Position? _lastPosition;
  bool _isTracking = false;

  LocationService(this._locationRepository, this._notificationService);

  /// Getter para verificar si está tracking activo
  bool get isTracking => _isTracking;

  /// Getter para la última posición conocida
  Position? get lastPosition => _lastPosition;

  /// Verifica si los servicios de ubicación están habilitados
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Obtiene la última ubicación conocida del dispositivo
  Future<LocationEntity?> getLastKnownLocation() async {
    try {
      final position = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: false,
      );

      if (position == null) return null;

      _lastPosition = position;

      return LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        pendingSync: true,
      );
    } catch (e) {
      debugPrint('Error getting last known location: $e');
      return null;
    }
  }

  /// Obtiene la posición actual del dispositivo
  Future<LocationEntity?> getCurrentLocation({
    LocationAccuracy accuracy = LocationAccuracy.best,
    Duration? timeLimit,
  }) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: accuracy,
        timeLimit: timeLimit ?? const Duration(seconds: 15),
        forceAndroidLocationManager: false,
      );

      _lastPosition = position;

      return LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        pendingSync: true,
      );
    } catch (e) {
      debugPrint('Error getting current location: $e');
      return null;
    }
  }

  /// Inicia el tracking de ubicación en tiempo real
  Future<void> startTracking({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 10, // metros
    Duration interval = const Duration(seconds: 20),
    bool forceAndroidLocationManager = false,
  }) async {
    // Verificar si ya está tracking
    if (_isTracking) {
      debugPrint('Tracking already active');
      return;
    }

    // Verificar servicios de ubicación
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceException(
        'Los servicios de ubicación están deshabilitados',
      );
    }

    // Configurar settings de ubicación
    late LocationSettings locationSettings;

    if (Theme.of(WidgetsBinding.instance.rootElement!).platform ==
        TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        intervalDuration: interval,
        forceLocationManager: forceAndroidLocationManager,
      );
    } else if (Theme.of(WidgetsBinding.instance.rootElement!).platform ==
        TargetPlatform.iOS) {
      locationSettings = AppleSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        pauseLocationUpdatesAutomatically: true,
        showBackgroundLocationIndicator: false,
      );
    } else {
      locationSettings = LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
      );
    }

    try {
      // Iniciar stream de posiciones
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        _onLocationUpdate,
        onError: _onLocationError,
        cancelOnError: false,
      );

      _isTracking = true;

      // Notificar que el tracking inició
      await _notificationService.showTrackingStarted();

      debugPrint('Location tracking started with settings:');
      debugPrint('- Accuracy: $accuracy');
      debugPrint('- Distance filter: ${distanceFilter}m');
      debugPrint('- Interval: ${interval.inSeconds}s');
    } catch (e) {
      debugPrint('Error starting location tracking: $e');
      await stopTracking();
      rethrow;
    }
  }

  /// Detiene el tracking de ubicación
  Future<void> stopTracking() async {
    if (!_isTracking) return;

    try {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      _isTracking = false;

      // Notificar que el tracking se detuvo
      await _notificationService.showTrackingStopped();

      debugPrint('Location tracking stopped');
    } catch (e) {
      debugPrint('Error stopping location tracking: $e');
    }
  }

  /// Maneja las actualizaciones de ubicación
  void _onLocationUpdate(Position position) async {
    try {
      _lastPosition = position;

      // Crear entidad de ubicación
      final locationEntity = LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        pendingSync: true,
      );

      // Guardar localmente
      await _locationRepository.saveLocationToHistory(locationEntity);

      // Intentar sincronizar inmediatamente
      try {
        // Usar el método de sincronización pendiente
        final syncedCount = await _locationRepository.syncPendingLocations();
        if (syncedCount > 0) {
          debugPrint(
            'Location synced: ${position.latitude}, ${position.longitude}',
          );
        }
      } catch (syncError) {
        debugPrint('Sync failed, location saved locally: $syncError');
        // La ubicación queda marcada como pendingSync = true
      }

      // Opcional: Notificar nueva ubicación (puede ser muy frecuente)
      // await _notificationService.showNewLocation(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('Error processing location update: $e');
    }
  }

  /// Maneja errores del stream de ubicación
  void _onLocationError(dynamic error) {
    debugPrint('Location stream error: $error');

    // En caso de error crítico, detener tracking
    if (error is LocationServiceDisabledException) {
      stopTracking();
    }
  }

  /// Calcula la distancia entre dos posiciones en metros
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Calcula el bearing (dirección) entre dos posiciones
  double calculateBearing(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.bearingBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Abre la configuración de ubicación del sistema
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (e) {
      debugPrint('Error opening location settings: $e');
      return false;
    }
  }

  /// Limpia recursos y detiene tracking
  Future<void> dispose() async {
    await stopTracking();
  }
}

/// Excepción personalizada para servicios de ubicación
class LocationServiceException implements Exception {
  final String message;

  const LocationServiceException(this.message);

  @override
  String toString() => 'LocationServiceException: $message';
}

/// Settings específicos para Android
class AndroidSettings extends LocationSettings {
  final Duration intervalDuration;
  final bool forceLocationManager;

  const AndroidSettings({
    super.accuracy = LocationAccuracy.best,
    super.distanceFilter = 0,
    this.intervalDuration = const Duration(seconds: 20),
    this.forceLocationManager = false,
  });
}

/// Settings específicos para iOS
class AppleSettings extends LocationSettings {
  final bool pauseLocationUpdatesAutomatically;
  final bool showBackgroundLocationIndicator;

  const AppleSettings({
    super.accuracy = LocationAccuracy.best,
    super.distanceFilter = 0,
    this.pauseLocationUpdatesAutomatically = true,
    this.showBackgroundLocationIndicator = false,
  });
}
