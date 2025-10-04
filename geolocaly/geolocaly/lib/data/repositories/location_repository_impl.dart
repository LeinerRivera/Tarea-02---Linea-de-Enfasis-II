import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/repositories/location_repository.dart';
import '../../domain/entities/location_entity.dart';
import '../datasources/local/hive_local_datasource.dart';
import '../datasources/remote/location_remote_datasource.dart';
import '../models/location_model.dart';

/// Implementación del repositorio de ubicación con sincronización
class LocationRepositoryImpl implements LocationRepository {
  final HiveLocalDataSource _localDataSource;
  final LocationRemoteDataSource _remoteDataSource;
  StreamController<LocationEntity>? _locationStreamController;
  StreamSubscription<Position>? _positionStreamSubscription;
  bool _isTrackingActive = false;

  LocationRepositoryImpl({
    required HiveLocalDataSource localDataSource,
    required LocationRemoteDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  @override
  Future<LocationEntity> getCurrentLocation() async {
    try {
      // Verificar permisos
      if (!await hasLocationPermission()) {
        throw Exception('Permisos de ubicación no concedidos');
      }

      // Verificar servicio de ubicación
      if (!await isLocationServiceEnabled()) {
        throw Exception('Servicio de ubicación deshabilitado');
      }

      // Obtener posición actual
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      // Crear entidad de ubicación
      final location = LocationEntity(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        altitude: position.altitude,
        speed: position.speed,
        heading: position.heading,
      );

      return location;
    } catch (e) {
      throw Exception('Error al obtener ubicación actual: $e');
    }
  }

  @override
  Stream<LocationEntity> startLocationTracking({int intervalSeconds = 20}) {
    if (_isTrackingActive) {
      throw Exception('El tracking ya está activo');
    }

    _locationStreamController = StreamController<LocationEntity>.broadcast();
    _isTrackingActive = true;

    _startLocationStream(intervalSeconds);

    return _locationStreamController!.stream;
  }

  @override
  Future<void> stopLocationTracking() async {
    _isTrackingActive = false;
    await _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;

    await _locationStreamController?.close();
    _locationStreamController = null;
  }

  @override
  bool get isTrackingActive => _isTrackingActive;

  @override
  Future<void> saveLocationToHistory(LocationEntity location) async {
    try {
      final locationModel = LocationModel.fromEntity(location);
      await _localDataSource.saveLocation(locationModel);
    } catch (e) {
      throw Exception('Error al guardar ubicación en historial: $e');
    }
  }

  @override
  Future<List<LocationEntity>> getLocationHistory({int limit = 100}) async {
    try {
      final locationModels = await _localDataSource.getLocationHistory(
        limit: limit,
      );
      return locationModels.map((model) => model.toEntity()).toList();
    } catch (e) {
      throw Exception('Error al obtener historial de ubicaciones: $e');
    }
  }

  @override
  Future<void> clearLocationHistory() async {
    try {
      await _localDataSource.clearLocationHistory();
    } catch (e) {
      throw Exception('Error al limpiar historial: $e');
    }
  }

  @override
  Future<LocationEntity?> getLastKnownLocation() async {
    try {
      final locationModel = await _localDataSource.getLastKnownLocation();
      return locationModel?.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<bool> hasLocationPermission() async {
    try {
      final permission = await Permission.location.status;
      return permission == PermissionStatus.granted;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> requestLocationPermission() async {
    try {
      final permission = await Permission.location.request();
      return permission == PermissionStatus.granted;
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

  /// Inicia el stream de posiciones
  void _startLocationStream(int intervalSeconds) {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // metros
    );

    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        if (_isTrackingActive && _locationStreamController != null) {
          final location = LocationEntity(
            latitude: position.latitude,
            longitude: position.longitude,
            timestamp: DateTime.now(),
            accuracy: position.accuracy,
            altitude: position.altitude,
            speed: position.speed,
            heading: position.heading,
          );

          _locationStreamController!.add(location);
        }
      },
      onError: (error) {
        if (_locationStreamController != null) {
          _locationStreamController!.addError(
            Exception('Error en stream de ubicación: $error'),
          );
        }
      },
    );

    // Timer para controlar la frecuencia de actualizaciones (cada 20 segundos)
    Timer.periodic(Duration(seconds: intervalSeconds), (timer) {
      if (!_isTrackingActive) {
        timer.cancel();
      }
    });
  }

  @override
  Future<void> syncHistory() async {
    try {
      // 1. Obtener historial del servidor
      final remoteLocations = await _remoteDataSource.getLocationHistory();

      // 2. Guardar ubicaciones remotas localmente
      for (final locationModel in remoteLocations) {
        await _localDataSource.saveLocation(locationModel);
      }

      // 3. Sincronizar ubicaciones pendientes
      await syncPendingLocations();
    } catch (e) {
      throw Exception('Error en sincronización: $e');
    }
  }

  @override
  Future<int> syncPendingLocations() async {
    try {
      final pendingLocations = await getPendingLocations();
      if (pendingLocations.isEmpty) return 0;

      int syncedCount = 0;

      // Enviar ubicaciones pendientes una por una
      for (final location in pendingLocations) {
        try {
          final locationModel = LocationModel.fromEntity(location);
          await _remoteDataSource.postLocation(locationModel);

          // Marcar como sincronizado
          await markLocationAsSynced(location);
          syncedCount++;
        } catch (e) {
          // Si falla una ubicación, continuar con las siguientes
          print('Error sincronizando ubicación: $e');
        }
      }

      return syncedCount;
    } catch (e) {
      throw Exception('Error sincronizando ubicaciones pendientes: $e');
    }
  }

  @override
  Future<List<LocationEntity>> getPendingLocations() async {
    try {
      final allLocations = await getLocationHistory();
      return allLocations.where((location) => location.pendingSync).toList();
    } catch (e) {
      throw Exception('Error obteniendo ubicaciones pendientes: $e');
    }
  }

  @override
  Future<void> markLocationAsSynced(LocationEntity location) async {
    try {
      // Crear una copia marcada como sincronizada
      final syncedLocation = location.copyWith(pendingSync: false);
      final syncedModel = LocationModel.fromEntity(syncedLocation);

      // Actualizar en el storage local
      await _localDataSource.updateLocation(syncedModel);
    } catch (e) {
      throw Exception('Error marcando ubicación como sincronizada: $e');
    }
  }
}
