import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../domain/repositories/location_repository.dart';
import '../../../domain/entities/location_entity.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/location_service.dart';
import 'location_state.dart';

/// Cubit para manejo de geolocalización con servicios especializados
class LocationCubit extends Cubit<LocationState> {
  final LocationRepository _locationRepository;
  final LocationService _locationService;
  final NotificationService _notificationService;

  Timer? _syncTimer;
  List<LocationEntity> _locationHistory = [];

  LocationCubit(
    this._locationRepository,
    this._locationService,
    this._notificationService,
  ) : super(const LocationInitial()) {
    // Inicializar servicio de notificaciones
    _notificationService.initialize();
    // Cargar historial inicial
    _loadInitialHistory();
  }

  /// Carga el historial inicial al inicializar
  Future<void> _loadInitialHistory() async {
    try {
      _locationHistory = await _locationRepository.getLocationHistory();
    } catch (e) {
      debugPrint('Error loading initial history: $e');
    }
  }

  /// Inicia el seguimiento de ubicación usando LocationService
  Future<void> startTracking() async {
    try {
      emit(const LocationLoading());

      // Verificar si ya está tracking
      if (_locationService.isTracking) {
        emit(
          const LocationError(
            message: 'El tracking ya está activo',
            errorCode: 'ALREADY_TRACKING',
          ),
        );
        return;
      }

      // Verificar si el servicio de ubicación está habilitado
      final isServiceEnabled =
          await _locationService.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        emit(
          const LocationError(
            message: 'Servicio de ubicación deshabilitado',
            errorCode: 'SERVICE_DISABLED',
          ),
        );
        return;
      }

      // Sincronizar historial al iniciar
      try {
        await syncHistory();
      } catch (e) {
        debugPrint('Warning: Error en sincronización inicial: $e');
      }

      // Cargar historial existente
      _locationHistory = await _locationRepository.getLocationHistory();

      // Obtener ubicación inicial
      final initialLocation = await _locationService.getCurrentLocation();
      if (initialLocation != null) {
        _locationHistory.insert(0, initialLocation);

        // Limitar historial
        if (_locationHistory.length > 100) {
          _locationHistory = _locationHistory.take(100).toList();
        }

        emit(
          LocationTracking(
            currentLocation: initialLocation,
            locationHistory: List.from(_locationHistory),
          ),
        );
      }

      // Iniciar tracking con LocationService
      await _locationService.startTracking(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // 10 metros
        interval: const Duration(seconds: 20),
      );

      // Configurar sincronización periódica cada 5 minutos
      _setupPeriodicSync();
    } catch (error) {
      emit(
        LocationError(
          message: 'Error al iniciar tracking: $error',
          errorCode: 'START_TRACKING_ERROR',
        ),
      );
    }
  }

  /// Detiene el seguimiento de ubicación
  Future<void> stopTracking() async {
    try {
      // Detener LocationService
      await _locationService.stopTracking();

      // Cancelar sincronización periódica
      _syncTimer?.cancel();
      _syncTimer = null;

      final lastLocation =
          _locationHistory.isNotEmpty ? _locationHistory.first : null;
      emit(LocationStopped(lastKnownLocation: lastLocation));
    } catch (error) {
      emit(
        LocationError(
          message: 'Error al detener tracking: $error',
          errorCode: 'STOP_TRACKING_ERROR',
        ),
      );
    }
  }

  /// Obtiene una ubicación puntual (sin iniciar tracking)
  Future<void> getCurrentLocation() async {
    try {
      emit(const LocationLoading());

      final location = await _locationRepository.getCurrentLocation();

      emit(
        LocationTracking(
          currentLocation: location,
          locationHistory: _locationHistory,
        ),
      );
    } catch (error) {
      emit(
        const LocationError(
          message: 'Error al obtener ubicación actual',
          errorCode: 'GET_LOCATION_ERROR',
        ),
      );
    }
  }

  /// Limpia el historial de ubicaciones
  Future<void> clearHistory() async {
    try {
      await _locationRepository.clearLocationHistory();
      _locationHistory.clear();

      // Si hay tracking activo, mantener ubicación actual
      final currentState = state;
      if (currentState is LocationTracking) {
        emit(
          LocationTracking(
            currentLocation: currentState.currentLocation,
            locationHistory: [],
          ),
        );
      }
    } catch (error) {
      emit(
        const LocationError(
          message: 'Error al limpiar historial',
          errorCode: 'CLEAR_HISTORY_ERROR',
        ),
      );
    }
  }

  /// Verifica si el tracking está activo
  bool get isTrackingActive => _locationRepository.isTrackingActive;

  /// Obtiene la ubicación actual del estado
  LocationEntity? get currentLocation {
    final currentState = state;
    if (currentState is LocationTracking) {
      return currentState.currentLocation;
    } else if (currentState is LocationStopped) {
      return currentState.lastKnownLocation;
    }
    return null;
  }

  /// Obtiene el historial de ubicaciones
  List<LocationEntity> get locationHistory => List.from(_locationHistory);

  /// Sincroniza el historial con el servidor
  Future<void> syncHistory() async {
    try {
      await _locationRepository.syncHistory();
    } catch (e) {
      // Error en sincronización no debe bloquear la funcionalidad local
      print('Warning: Error en sincronización de historial: $e');
      rethrow;
    }
  }

  /// Intenta sincronizar una ubicación específica
  /// Configura sincronización periódica cada 5 minutos
  void _setupPeriodicSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      try {
        final syncedCount = await _locationRepository.syncPendingLocations();
        if (syncedCount > 0) {
          print('Sincronizadas $syncedCount ubicaciones pendientes');

          // Mostrar notificación de sincronización exitosa
          await _notificationService.showSyncSuccess(syncedCount);

          // Recargar historial para reflejar los cambios
          _locationHistory = await _locationRepository.getLocationHistory();

          // Emitir estado actualizado si estamos en tracking
          final currentState = state;
          if (currentState is LocationTracking) {
            emit(
              LocationTracking(
                currentLocation: currentState.currentLocation,
                locationHistory: List.from(_locationHistory),
              ),
            );
          }
        }
      } catch (e) {
        print('Error en sincronización periódica: $e');

        // Mostrar notificación de error si hay ubicaciones pendientes
        final pendingCount =
            _locationHistory.where((l) => l.pendingSync).length;
        if (pendingCount > 0) {
          await _notificationService.showSyncError(pendingCount);
        }
      }
    });
  }

  /// Recarga el historial de ubicaciones desde el repositorio
  Future<void> reloadHistory() async {
    try {
      _locationHistory = await _locationRepository.getLocationHistory();

      // Emitir estado actualizado si estamos tracking
      if (state is LocationTracking) {
        final currentState = state as LocationTracking;
        emit(
          LocationTracking(
            currentLocation: currentState.currentLocation,
            locationHistory: List.from(_locationHistory),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error reloading history: $e');
    }
  }

  @override
  Future<void> close() async {
    _syncTimer?.cancel();
    await _locationService.dispose();
    return super.close();
  }
}
