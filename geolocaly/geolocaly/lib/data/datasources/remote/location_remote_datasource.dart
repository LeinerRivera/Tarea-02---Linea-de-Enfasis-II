import '../../models/location_model.dart';

/// Data source remoto para operaciones con ubicaciones
abstract class LocationRemoteDataSource {
  /// Obtiene el historial de ubicaciones del usuario
  Future<List<LocationModel>> getLocationHistory();

  /// Envía una nueva ubicación al servidor
  Future<void> postLocation(LocationModel location);

  /// Envía múltiples ubicaciones al servidor
  Future<void> postMultipleLocations(List<LocationModel> locations);
}

/// Implementación del data source remoto de ubicaciones (Mock)
class LocationRemoteDataSourceImpl implements LocationRemoteDataSource {
  LocationRemoteDataSourceImpl();

  @override
  Future<List<LocationModel>> getLocationHistory() async {
    // Simular delay de red
    await Future.delayed(const Duration(milliseconds: 500));

    // Retornar datos mock de historial de ubicaciones más realistas
    return [
      LocationModel(
        latitude: -17.3936,
        longitude: -66.1570,
        accuracy: 5.0,
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        speed: 0.0,
      ),
      LocationModel(
        latitude: -17.3931,
        longitude: -66.1580,
        accuracy: 3.0,
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        speed: 15.5,
      ),
      LocationModel(
        latitude: -17.3925,
        longitude: -66.1575,
        accuracy: 4.0,
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
        speed: 25.0,
      ),
      LocationModel(
        latitude: -17.3920,
        longitude: -66.1565,
        accuracy: 6.0,
        timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
        speed: 10.0,
      ),
      LocationModel(
        latitude: -17.3915,
        longitude: -66.1560,
        accuracy: 5.5,
        timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
        speed: 0.0,
      ),
    ];
  }

  @override
  Future<void> postLocation(LocationModel location) async {
    // Simular delay de envío
    await Future.delayed(const Duration(milliseconds: 300));

    // Simular éxito en el envío
    print(
      'Mock: Ubicación enviada - Lat: ${location.latitude}, Lng: ${location.longitude}',
    );
  }

  @override
  Future<void> postMultipleLocations(List<LocationModel> locations) async {
    // Simular delay de envío múltiple
    await Future.delayed(const Duration(milliseconds: 800));

    // Simular éxito en el envío múltiple
    print('Mock: ${locations.length} ubicaciones enviadas al servidor');
  }
}
