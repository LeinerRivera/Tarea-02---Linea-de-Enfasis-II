import 'package:hive/hive.dart';
import '../../../core/constants/app_constants.dart';
import '../../models/location_model.dart';

/// Data source para cache local con Hive (historial de ubicaciones)
abstract class HiveLocalDataSource {
  /// Guarda una ubicación en el historial
  Future<void> saveLocation(LocationModel location);

  /// Actualiza una ubicación existente
  Future<void> updateLocation(LocationModel location);

  /// Obtiene el historial de ubicaciones
  Future<List<LocationModel>> getLocationHistory({int limit = 100});

  /// Obtiene la última ubicación conocida
  Future<LocationModel?> getLastKnownLocation();

  /// Limpia todo el historial de ubicaciones
  Future<void> clearLocationHistory();

  /// Obtiene el número de ubicaciones guardadas
  Future<int> getLocationCount();
}

/// Implementación del data source local con Hive
class HiveLocalDataSourceImpl implements HiveLocalDataSource {
  final Box _box;

  HiveLocalDataSourceImpl(this._box);

  @override
  Future<void> saveLocation(LocationModel location) async {
    try {
      final locationJson = location.toJson();

      // Usar timestamp como clave para ordenación automática
      final key = location.timestamp.millisecondsSinceEpoch.toString();

      await _box.put(key, locationJson);

      // Mantener límite de 100 registros
      await _maintainLocationLimit();
    } catch (e) {
      throw Exception('Error al guardar ubicación: $e');
    }
  }

  @override
  Future<void> updateLocation(LocationModel location) async {
    try {
      final locationJson = location.toJson();

      // Usar timestamp como clave para encontrar la ubicación existente
      final key = location.timestamp.millisecondsSinceEpoch.toString();

      // Actualizar la ubicación existente
      await _box.put(key, locationJson);
    } catch (e) {
      throw Exception('Error al actualizar ubicación: $e');
    }
  }

  @override
  Future<List<LocationModel>> getLocationHistory({int limit = 100}) async {
    try {
      final locations = <LocationModel>[];

      // Obtener todas las claves y ordenarlas (más reciente primero)
      final keys = _box.keys.cast<String>().toList();
      keys.sort((a, b) => b.compareTo(a)); // Orden descendente

      // Tomar solo el número solicitado
      final limitedKeys = keys.take(limit);

      for (final key in limitedKeys) {
        final locationJson = _box.get(key) as Map<String, dynamic>?;
        if (locationJson != null) {
          try {
            final location = LocationModel.fromJson(locationJson);
            locations.add(location);
          } catch (e) {
            // Si hay error al parsear una ubicación, eliminarla
            await _box.delete(key);
          }
        }
      }

      return locations;
    } catch (e) {
      throw Exception('Error al obtener historial de ubicaciones: $e');
    }
  }

  @override
  Future<LocationModel?> getLastKnownLocation() async {
    try {
      final history = await getLocationHistory(limit: 1);
      return history.isNotEmpty ? history.first : null;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearLocationHistory() async {
    try {
      await _box.clear();
    } catch (e) {
      throw Exception('Error al limpiar historial de ubicaciones: $e');
    }
  }

  @override
  Future<int> getLocationCount() async {
    try {
      return _box.length;
    } catch (e) {
      return 0;
    }
  }

  /// Mantiene el límite máximo de ubicaciones almacenadas
  Future<void> _maintainLocationLimit() async {
    try {
      final maxLocations = AppConstants.maxLocationHistoryRecords;

      if (_box.length > maxLocations) {
        // Obtener todas las claves ordenadas (más antigua primero)
        final keys = _box.keys.cast<String>().toList();
        keys.sort(); // Orden ascendente (más antigua primero)

        // Calcular cuántas eliminar
        final locationsToDelete = _box.length - maxLocations;

        // Eliminar las más antiguas
        for (int i = 0; i < locationsToDelete; i++) {
          await _box.delete(keys[i]);
        }
      }
    } catch (e) {
      // En caso de error, no hacer nada crítico
      print('Error al mantener límite de ubicaciones: $e');
    }
  }

  /// Obtiene estadísticas del historial
  Future<Map<String, dynamic>> getLocationStats() async {
    try {
      final count = await getLocationCount();
      final lastLocation = await getLastKnownLocation();

      return {
        'totalLocations': count,
        'lastLocationTime': lastLocation?.timestamp.toIso8601String(),
        'boxSize': _box.length,
      };
    } catch (e) {
      return {'error': 'Error al obtener estadísticas: $e'};
    }
  }
}
