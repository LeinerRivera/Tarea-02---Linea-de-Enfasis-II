import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/location_repository.dart';
import '../../../domain/entities/location_entity.dart';
import 'history_state.dart';

/// Cubit para manejar métricas y estadísticas del historial de ubicaciones
class HistoryCubit extends Cubit<HistoryState> {
  final LocationRepository _locationRepository;

  HistoryCubit(this._locationRepository) : super(const HistoryInitial());

  /// Calcula y carga todas las métricas del historial
  Future<void> loadMetrics() async {
    try {
      emit(const HistoryLoading());

      final locations = await _locationRepository.getLocationHistory();

      if (locations.isEmpty) {
        emit(
          const HistoryMetricsLoaded(
            totalLocations: 0,
            trackingDuration: Duration.zero,
            distanceTraveled: 0.0,
            syncedLocations: 0,
            pendingLocations: 0,
            syncPercentage: 0.0,
            frequentZone: 'Sin datos',
            locations: [],
          ),
        );
        return;
      }

      final metrics = await _calculateMetrics(locations);

      emit(
        HistoryMetricsLoaded(
          totalLocations: metrics.totalLocations,
          trackingDuration: metrics.trackingDuration,
          distanceTraveled: metrics.distanceTraveled,
          syncedLocations: metrics.syncedLocations,
          pendingLocations: metrics.pendingLocations,
          syncPercentage: metrics.syncPercentage,
          frequentZone: metrics.frequentZone,
          locations: locations,
        ),
      );
    } catch (error) {
      emit(HistoryError(message: 'Error al cargar métricas: $error'));
    }
  }

  /// Obtiene el total de ubicaciones registradas
  int getTotalLocations(List<LocationEntity> locations) {
    return locations.length;
  }

  /// Calcula la duración total de tracking basado en timestamps
  Duration getTrackingDuration(List<LocationEntity> locations) {
    if (locations.length < 2) return Duration.zero;

    // Ordenar por timestamp para calcular duración correctamente
    final sortedLocations = List<LocationEntity>.from(locations)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final firstTimestamp = sortedLocations.first.timestamp;
    final lastTimestamp = sortedLocations.last.timestamp;

    return lastTimestamp.difference(firstTimestamp);
  }

  /// Calcula la distancia total recorrida usando fórmula de Haversine
  double getDistanceTraveled(List<LocationEntity> locations) {
    if (locations.length < 2) return 0.0;

    // Ordenar por timestamp para calcular distancia correctamente
    final sortedLocations = List<LocationEntity>.from(locations)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    double totalDistance = 0.0;

    for (int i = 1; i < sortedLocations.length; i++) {
      final prev = sortedLocations[i - 1];
      final curr = sortedLocations[i];

      totalDistance += _calculateHaversineDistance(
        prev.latitude,
        prev.longitude,
        curr.latitude,
        curr.longitude,
      );
    }

    return totalDistance; // En kilómetros
  }

  /// Obtiene estadísticas de sincronización
  Map<String, int> getSyncStats(List<LocationEntity> locations) {
    final syncedCount = locations.where((loc) => !loc.pendingSync).length;
    final pendingCount = locations.where((loc) => loc.pendingSync).length;

    return {'synced': syncedCount, 'pending': pendingCount};
  }

  /// Calcula la zona más frecuente visitada usando clustering simple
  String getFrequentZone(List<LocationEntity> locations) {
    if (locations.isEmpty) return 'Sin datos';
    if (locations.length == 1) return 'Ubicación única';

    // Clustering simple por proximidad (radio de ~1km)
    const double clusterRadius = 0.01; // Aproximadamente 1km en grados
    final Map<String, int> zoneCounts = {};

    for (final location in locations) {
      final zoneKey = _getZoneKey(
        location.latitude,
        location.longitude,
        clusterRadius,
      );
      zoneCounts[zoneKey] = (zoneCounts[zoneKey] ?? 0) + 1;
    }

    // Encontrar la zona con más visitas
    String mostFrequentZone = zoneCounts.keys.first;
    int maxCount = zoneCounts.values.first;

    for (final entry in zoneCounts.entries) {
      if (entry.value > maxCount) {
        maxCount = entry.value;
        mostFrequentZone = entry.key;
      }
    }

    // Convertir coordenadas de vuelta a formato legible
    final coords = mostFrequentZone.split(',');
    final lat = double.parse(coords[0]);
    final lng = double.parse(coords[1]);

    return 'Zona ${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)} (${maxCount} visitas)';
  }

  /// Calcula todas las métricas de una vez
  Future<_MetricsResult> _calculateMetrics(
    List<LocationEntity> locations,
  ) async {
    final totalLocations = getTotalLocations(locations);
    final trackingDuration = getTrackingDuration(locations);
    final distanceTraveled = getDistanceTraveled(locations);
    final syncStats = getSyncStats(locations);
    final frequentZone = getFrequentZone(locations);

    final syncedLocations = syncStats['synced']!;
    final pendingLocations = syncStats['pending']!;
    final syncPercentage =
        totalLocations > 0 ? (syncedLocations / totalLocations) * 100 : 0.0;

    return _MetricsResult(
      totalLocations: totalLocations,
      trackingDuration: trackingDuration,
      distanceTraveled: distanceTraveled,
      syncedLocations: syncedLocations,
      pendingLocations: pendingLocations,
      syncPercentage: syncPercentage,
      frequentZone: frequentZone,
    );
  }

  /// Calcula distancia usando fórmula de Haversine
  double _calculateHaversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371.0; // Radio de la Tierra en kilómetros

    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);

    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  /// Convierte grados a radianes
  double _toRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  /// Genera una clave de zona para clustering
  String _getZoneKey(double lat, double lng, double radius) {
    // Redondear a la precisión del radio para agrupar ubicaciones cercanas
    final roundedLat = (lat / radius).round() * radius;
    final roundedLng = (lng / radius).round() * radius;
    return '${roundedLat.toStringAsFixed(3)},${roundedLng.toStringAsFixed(3)}';
  }
}

/// Clase auxiliar para retornar métricas calculadas
class _MetricsResult {
  final int totalLocations;
  final Duration trackingDuration;
  final double distanceTraveled;
  final int syncedLocations;
  final int pendingLocations;
  final double syncPercentage;
  final String frequentZone;

  _MetricsResult({
    required this.totalLocations,
    required this.trackingDuration,
    required this.distanceTraveled,
    required this.syncedLocations,
    required this.pendingLocations,
    required this.syncPercentage,
    required this.frequentZone,
  });
}
