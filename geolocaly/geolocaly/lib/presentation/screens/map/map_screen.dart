import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/di/dependency_injector.dart';
import '../../blocs/location/location_cubit.dart';
import '../../blocs/location/location_state.dart';

/// Pantalla de mapa que muestra la ubicación actual y el historial
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final PermissionService _permissionService = getIt<PermissionService>();
  final LocationService _locationService = getIt<LocationService>();
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _checkInitialLocationState();
  }

  /// Verifica el estado inicial de ubicación y permisos
  void _checkInitialLocationState() {
    final locationCubit = context.read<LocationCubit>();
    final currentState = locationCubit.state;

    // Solo iniciar tracking si no está ya activo
    if (currentState is! LocationTracking) {
      // La lógica de permisos ahora está dentro del LocationCubit
      locationCubit.startTracking();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<LocationCubit, LocationState>(
        listener: (context, state) {
          // Centrar el mapa en la nueva ubicación
          if (state is LocationTracking) {
            final newLocation = LatLng(
              state.currentLocation.latitude,
              state.currentLocation.longitude,
            );
            if (_currentLocation == null) {
              // Primera ubicación - centrar el mapa
              _mapController.move(newLocation, 15.0);
            }
            _currentLocation = newLocation;
          }
        },
        builder: (context, state) {
          return Stack(
            children: [
              // Mapa
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter:
                      _currentLocation ??
                      const LatLng(-12.0464, -77.0428), // Lima por defecto
                  initialZoom: 15.0,
                  minZoom: 3.0,
                  maxZoom: 18.0,
                ),
                children: [
                  // Capa de tiles
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.geolocaly.app',
                    maxZoom: 19,
                  ),
                  // Marcadores
                  MarkerLayer(markers: _buildMarkers(state)),
                  // Línea de ruta si hay historial
                  if (state is LocationTracking &&
                      state.locationHistory.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points:
                              state.locationHistory
                                  .map(
                                    (location) => LatLng(
                                      location.latitude,
                                      location.longitude,
                                    ),
                                  )
                                  .toList(),
                          color: Colors.blue.withOpacity(0.6),
                          strokeWidth: 3.0,
                        ),
                      ],
                    ),
                ],
              ),
              // Panel de información
              Positioned(
                top: MediaQuery.of(context).padding.top + 16,
                left: 16,
                right: 16,
                child: _buildInfoPanel(context, state),
              ),
              // Botones de control
              Positioned(
                bottom: 32,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Centrar en ubicación actual
                    FloatingActionButton(
                      heroTag: "center",
                      mini: true,
                      onPressed:
                          _currentLocation != null
                              ? () =>
                                  _mapController.move(_currentLocation!, 15.0)
                              : null,
                      child: const Icon(Icons.my_location),
                    ),
                    const SizedBox(height: 8),
                    // Toggle tracking
                    FloatingActionButton(
                      heroTag: "tracking",
                      mini: true,
                      backgroundColor:
                          state is LocationTracking ? Colors.red : Colors.green,
                      onPressed: () {
                        final cubit = context.read<LocationCubit>();
                        if (state is LocationTracking) {
                          cubit.stopTracking();
                        } else {
                          cubit.startTracking();
                        }
                      },
                      child: Icon(
                        state is LocationTracking
                            ? Icons.stop
                            : Icons.play_arrow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Marker> _buildMarkers(LocationState state) {
    final markers = <Marker>[];

    if (state is! LocationTracking) return markers;

    // Marcador de ubicación actual
    markers.add(
      Marker(
        point: LatLng(
          state.currentLocation.latitude,
          state.currentLocation.longitude,
        ),
        width: 40,
        height: 40,
        child: Container(
          decoration: BoxDecoration(
            color:
                state.currentLocation.pendingSync ? Colors.orange : Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.location_on, color: Colors.white, size: 24),
        ),
      ),
    );

    // Marcadores del historial (excluyendo la ubicación actual)
    for (int i = 0; i < state.locationHistory.length; i++) {
      final location = state.locationHistory[i];

      // No duplicar la ubicación actual (comparar por timestamp)
      if (location.timestamp == state.currentLocation.timestamp) {
        continue;
      }

      markers.add(
        Marker(
          point: LatLng(location.latitude, location.longitude),
          width: 30,
          height: 30,
          child: Container(
            decoration: BoxDecoration(
              color:
                  location.pendingSync
                      ? Colors.orange.withOpacity(0.7)
                      : Colors.grey.withOpacity(0.7),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: Text(
                '${i + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  Widget _buildInfoPanel(BuildContext context, LocationState state) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  state is LocationTracking
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: state is LocationTracking ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  state is LocationTracking
                      ? 'Rastreando ubicación'
                      : 'Rastreo pausado',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const Spacer(),
                // No hay estado de sincronización en LocationState actual
              ],
            ),
            if (state is LocationTracking) ...[
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Lat: ${state.currentLocation.latitude.toStringAsFixed(6)}, '
                      'Lng: ${state.currentLocation.longitude.toStringAsFixed(6)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${state.currentLocation.timestamp.toLocal().toString().split('.')[0]}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              // Botones de control de tracking
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (_locationService.isTracking) ...[
                    ElevatedButton.icon(
                      onPressed: () => _stopTracking(context),
                      icon: const Icon(Icons.stop, size: 16),
                      label: const Text('Detener'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ] else ...[
                    ElevatedButton.icon(
                      onPressed: () => _startTrackingWithPermissions(context),
                      icon: const Icon(Icons.play_arrow, size: 16),
                      label: const Text('Iniciar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => _centerOnCurrentLocation(),
                    icon: const Icon(Icons.my_location, size: 16),
                    label: const Text('Centrar'),
                  ),
                ],
              ),
            ],
            if (state is LocationTracking &&
                state.locationHistory.isNotEmpty) ...[
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.history, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${state.locationHistory.length} ubicaciones registradas',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  Text(
                    '${state.locationHistory.where((l) => l.pendingSync).length} pendientes',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.orange),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Inicia tracking verificando permisos primero
  Future<void> _startTrackingWithPermissions(BuildContext context) async {
    try {
      // Verificar permisos de ubicación
      final hasPermission = await _permissionService.ensureLocationPermission(
        context,
      );
      if (!hasPermission) {
        _showErrorSnackBar(
          context,
          'Se requieren permisos de ubicación para continuar',
        );
        return;
      }

      // Verificar si el servicio de ubicación está habilitado
      final isServiceEnabled =
          await _locationService.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        final shouldOpenSettings = await _showLocationServiceDialog(context);
        if (shouldOpenSettings) {
          await _locationService.openLocationSettings();
        }
        return;
      }

      // Iniciar tracking
      if (mounted) {
        context.read<LocationCubit>().startTracking();
      }
    } catch (e) {
      _showErrorSnackBar(context, 'Error al iniciar tracking: $e');
    }
  }

  /// Detiene el tracking
  void _stopTracking(BuildContext context) {
    context.read<LocationCubit>().stopTracking();
  }

  /// Centra el mapa en la ubicación actual
  void _centerOnCurrentLocation() {
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 15.0);
    }
  }

  /// Muestra diálogo para habilitar servicios de ubicación
  Future<bool> _showLocationServiceDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.location_off, color: Colors.orange),
                SizedBox(width: 8),
                Text('GPS deshabilitado'),
              ],
            ),
            content: const Text(
              'Los servicios de ubicación están deshabilitados. Para usar el tracking, necesitas habilitarlos en la configuración del dispositivo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Abrir configuración'),
              ),
            ],
          ),
    );

    return result ?? false;
  }

  /// Muestra un SnackBar con mensaje de error
  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }
}
