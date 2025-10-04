import 'package:equatable/equatable.dart';
import '../../../domain/entities/location_entity.dart';

/// Estados del HistoryCubit para métricas de historial
abstract class HistoryState extends Equatable {
  const HistoryState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial
class HistoryInitial extends HistoryState {
  const HistoryInitial();
}

/// Estado de carga de métricas
class HistoryLoading extends HistoryState {
  const HistoryLoading();
}

/// Estado con métricas calculadas
class HistoryMetricsLoaded extends HistoryState {
  final int totalLocations;
  final Duration trackingDuration;
  final double distanceTraveled; // en kilómetros
  final int syncedLocations;
  final int pendingLocations;
  final double syncPercentage;
  final String frequentZone;
  final List<LocationEntity> locations;

  const HistoryMetricsLoaded({
    required this.totalLocations,
    required this.trackingDuration,
    required this.distanceTraveled,
    required this.syncedLocations,
    required this.pendingLocations,
    required this.syncPercentage,
    required this.frequentZone,
    required this.locations,
  });

  @override
  List<Object?> get props => [
    totalLocations,
    trackingDuration,
    distanceTraveled,
    syncedLocations,
    pendingLocations,
    syncPercentage,
    frequentZone,
    locations,
  ];

  @override
  String toString() =>
      'HistoryMetricsLoaded(total: $totalLocations, distance: ${distanceTraveled.toStringAsFixed(2)}km)';
}

/// Estado de error
class HistoryError extends HistoryState {
  final String message;

  const HistoryError({required this.message});

  @override
  List<Object?> get props => [message];

  @override
  String toString() => 'HistoryError(message: $message)';
}
