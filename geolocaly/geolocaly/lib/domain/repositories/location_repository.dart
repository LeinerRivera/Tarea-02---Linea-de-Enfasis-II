import '../entities/location_entity.dart';
import '../../core/errors/app_errors.dart';

/// Repositorio de ubicación - Define contratos para operaciones de geolocalización
abstract class LocationRepository {
  /// Obtiene la ubicación actual del dispositivo
  ///
  /// Retorna:
  /// - [LocationEntity] con la ubicación actual
  /// - Lanza [PermissionError] si no hay permisos
  /// - Lanza [LocationError] si el servicio está deshabilitado
  Future<LocationEntity> getCurrentLocation();

  /// Inicia el seguimiento continuo de ubicación
  ///
  /// Parámetros:
  /// - [intervalSeconds]: Intervalo en segundos para actualizaciones (default: 20)
  ///
  /// Retorna:
  /// - [Stream<LocationEntity>] con actualizaciones de ubicación
  /// - Lanza [PermissionError] si no hay permisos
  /// - Lanza [LocationError] si hay problemas con el GPS
  Stream<LocationEntity> startLocationTracking({int intervalSeconds = 20});

  /// Detiene el seguimiento de ubicación
  Future<void> stopLocationTracking();

  /// Verifica si el seguimiento está activo
  bool get isTrackingActive;

  /// Guarda una ubicación en el historial local
  ///
  /// Parámetros:
  /// - [location]: Ubicación a guardar
  ///
  /// Lanza [StorageError] si no se puede almacenar
  Future<void> saveLocationToHistory(LocationEntity location);

  /// Obtiene el historial de ubicaciones almacenado localmente
  ///
  /// Parámetros:
  /// - [limit]: Número máximo de registros (default: 100)
  ///
  /// Retorna:
  /// - [List<LocationEntity>] ordenada por timestamp (más reciente primero)
  Future<List<LocationEntity>> getLocationHistory({int limit = 100});

  /// Limpia todo el historial de ubicaciones
  ///
  /// Lanza [StorageError] si hay problemas al eliminar
  Future<void> clearLocationHistory();

  /// Obtiene la última ubicación conocida del historial
  ///
  /// Retorna:
  /// - [LocationEntity] si hay al menos una ubicación guardada
  /// - [null] si no hay historial
  Future<LocationEntity?> getLastKnownLocation();

  /// Verifica si hay permisos de ubicación concedidos
  Future<bool> hasLocationPermission();

  /// Solicita permisos de ubicación al usuario
  ///
  /// Retorna:
  /// - [true] si los permisos fueron concedidos
  /// - [false] si fueron denegados
  Future<bool> requestLocationPermission();

  /// Verifica si el servicio de ubicación está habilitado
  Future<bool> isLocationServiceEnabled();

  /// Sincroniza el historial local con el servidor
  ///
  /// Obtiene ubicaciones del servidor y las guarda localmente,
  /// envía ubicaciones pendientes de sincronización
  ///
  /// Lanza [NetworkError] si hay problemas de conectividad
  Future<void> syncHistory();

  /// Envía ubicaciones pendientes de sincronización al servidor
  ///
  /// Retorna el número de ubicaciones sincronizadas exitosamente
  Future<int> syncPendingLocations();

  /// Obtiene ubicaciones pendientes de sincronización
  Future<List<LocationEntity>> getPendingLocations();

  /// Marca una ubicación como sincronizada
  Future<void> markLocationAsSynced(LocationEntity location);
}
