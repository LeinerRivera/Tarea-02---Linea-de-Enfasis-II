import '../../domain/repositories/location_repository.dart';
import '../../domain/entities/location_entity.dart';
import '../datasources/local/location_local_datasource.dart';
import '../datasources/local/secure_storage_datasource.dart';
import '../models/location_model.dart';
import 'package:geolocator/geolocator.dart';

/// Implementación del repositorio de ubicaciones usando SQLite local
class LocationRepositoryLocalImpl implements LocationRepository {
  final LocationLocalDataSource _localDataSource;
  final SecureStorageDataSource _secureStorageDataSource;

  Stream<LocationEntity>? _locationStream;
  bool _isTrackingActive = false;

  LocationRepositoryLocalImpl({
    required LocationLocalDataSource localDataSource,
    required SecureStorageDataSource secureStorageDataSource,
  }) : _localDataSource = localDataSource,
       _secureStorageDataSource = secureStorageDataSource;

  @override
  Future<LocationEntity> getCurrentLocation() async {
    try {
      // Verificar permisos
      if (!await hasLocationPermission()) {
        throw Exception('Sin permisos de ubicación');
      }

      // Verificar servicio
      if (!await isLocationServiceEnabled()) {
        throw Exception('Servicio de ubicación deshabilitado');
      }

      // Obtener ubicación actual usando Geolocator
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final location = LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        altitude: position.altitude,
        speed: position.speed,
        heading: position.heading,
        timestamp: DateTime.now(),
      );

      // Guardar en historial
      await saveLocationToHistory(location);

      return location;
    } catch (e) {
      throw Exception('Error al obtener ubicación actual: $e');
    }
  }

  @override
  Stream<LocationEntity> startLocationTracking({int intervalSeconds = 20}) {
    if (_isTrackingActive) {
      return _locationStream!;
    }

    _isTrackingActive = true;

    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // metros
      timeLimit: Duration(seconds: intervalSeconds),
    );

    _locationStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).map((position) {
      final location = LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        altitude: position.altitude,
        speed: position.speed,
        heading: position.heading,
        timestamp: DateTime.now(),
      );

      // Guardar en historial de forma asíncrona
      saveLocationToHistory(location).catchError((error) {
        print('Error guardando ubicación: $error');
      });

      return location;
    });

    return _locationStream!;
  }

  @override
  Future<void> stopLocationTracking() async {
    _isTrackingActive = false;
    _locationStream = null;
  }

  @override
  bool get isTrackingActive => _isTrackingActive;

  @override
  Future<void> saveLocationToHistory(LocationEntity location) async {
    try {
      final userId = await _getCurrentUserId();

      // Convertir entity a model y agregar userId
      final locationModel = LocationModel.fromEntity(location);
      final locationData = locationModel.toJson();
      locationData['user_id'] = userId;

      final locationWithUserId = LocationModel.fromJson(locationData);

      await _localDataSource.saveLocation(locationWithUserId);
    } catch (e) {
      throw Exception('Error al guardar ubicación: $e');
    }
  }

  @override
  Future<List<LocationEntity>> getLocationHistory({int limit = 100}) async {
    try {
      final userId = await _getCurrentUserId();
      final locationModels = await _localDataSource.getLocationHistory(
        userId,
        limit: limit,
      );

      return locationModels.map((model) => model.toEntity()).toList();
    } catch (e) {
      throw Exception('Error al obtener historial: $e');
    }
  }

  @override
  Future<void> clearLocationHistory() async {
    try {
      final userId = await _getCurrentUserId();
      await _localDataSource.deleteUserLocations(userId);
    } catch (e) {
      throw Exception('Error al limpiar historial: $e');
    }
  }

  @override
  Future<LocationEntity?> getLastKnownLocation() async {
    try {
      final userId = await _getCurrentUserId();
      final locationModel = await _localDataSource.getLastLocation(userId);

      return locationModel?.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<bool> hasLocationPermission() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> requestLocationPermission() async {
    try {
      final permission = await Geolocator.requestPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      return false;
    }
  }

  @override
  Future<void> syncHistory() async {
    try {
      // En una implementación real, aquí obtendrías datos del servidor
      // Por ahora, no hacemos nada ya que trabajamos completamente local
      print('Sync history: No hay servidor remoto configurado');
    } catch (e) {
      throw Exception('Error al sincronizar historial: $e');
    }
  }

  @override
  Future<int> syncPendingLocations() async {
    try {
      final pendingLocations = await getPendingLocations();

      if (pendingLocations.isEmpty) {
        return 0;
      }

      // En una implementación real, aquí enviarías las ubicaciones al servidor
      // Por ahora, las marcamos como sincronizadas
      for (final location in pendingLocations) {
        await markLocationAsSynced(location);
      }

      return pendingLocations.length;
    } catch (e) {
      throw Exception('Error al sincronizar ubicaciones: $e');
    }
  }

  @override
  Future<List<LocationEntity>> getPendingLocations() async {
    try {
      final userId = await _getCurrentUserId();
      final locationModels = await _localDataSource.getPendingLocations(userId);

      return locationModels.map((model) => model.toEntity()).toList();
    } catch (e) {
      throw Exception('Error al obtener ubicaciones pendientes: $e');
    }
  }

  @override
  Future<void> markLocationAsSynced(LocationEntity location) async {
    try {
      // Generar ID único para la ubicación si no tiene
      final locationId = DateTime.now().millisecondsSinceEpoch.toString();
      await _localDataSource.markLocationsSynced([locationId]);
    } catch (e) {
      throw Exception('Error al marcar ubicación como sincronizada: $e');
    }
  }

  /// Métodos adicionales para gestión local

  /// Limpia ubicaciones antiguas
  Future<void> cleanOldLocations({Duration? olderThan}) async {
    try {
      final userId = await _getCurrentUserId();
      final cutoffDate = DateTime.now().subtract(
        olderThan ?? const Duration(days: 30),
      );

      await _localDataSource.deleteOldLocations(userId, cutoffDate);
    } catch (e) {
      throw Exception('Error al limpiar ubicaciones antiguas: $e');
    }
  }

  /// Obtiene estadísticas de ubicaciones
  Future<Map<String, dynamic>> getLocationStats() async {
    try {
      final userId = await _getCurrentUserId();
      return await _localDataSource.getLocationStats(userId);
    } catch (e) {
      throw Exception('Error al obtener estadísticas: $e');
    }
  }

  /// Obtiene el ID del usuario actual
  Future<String> _getCurrentUserId() async {
    final userId = await _secureStorageDataSource.getUserId();

    if (userId == null) {
      throw Exception('Usuario no autenticado');
    }

    return userId;
  }
}
