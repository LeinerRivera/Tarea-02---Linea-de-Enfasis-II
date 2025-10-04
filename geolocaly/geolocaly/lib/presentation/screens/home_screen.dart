import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/location/location_cubit.dart';
import '../blocs/location/location_state.dart';
import '../blocs/user/user_bloc.dart';
import '../blocs/user/user_event.dart';
import '../blocs/user/user_state.dart';

/// Pantalla principal de la aplicación
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Cargar perfil de usuario al iniciar
    context.read<UserBloc>().add(const LoadUserProfile());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GeoLocaly'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'refresh':
                  _refreshProfile();
                  break;
                case 'logout':
                  _logout();
                  break;
              }
            },
            itemBuilder:
                (context) => [
                  const PopupMenuItem(
                    value: 'refresh',
                    child: ListTile(
                      leading: Icon(Icons.refresh),
                      title: Text('Refrescar'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'logout',
                    child: ListTile(
                      leading: Icon(Icons.logout),
                      title: Text('Cerrar Sesión'),
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _refreshProfile();
          // Esperar un momento para la animación
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sección de perfil de usuario
              _buildUserProfileSection(),
              const SizedBox(height: 24),

              // Sección de ubicación
              _buildLocationSection(),
              const SizedBox(height: 24),

              // Sección de historial
              _buildLocationHistorySection(),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildLocationFAB(),
    );
  }

  /// Construye la sección del perfil de usuario
  Widget _buildUserProfileSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Perfil de Usuario',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            BlocBuilder<UserBloc, UserState>(
              builder: (context, state) {
                if (state is UserLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is UserLoaded) {
                  final user = state.user;
                  return Column(
                    children: [
                      _buildUserInfoRow(Icons.person, 'Nombre', user.name),
                      _buildUserInfoRow(Icons.email, 'Email', user.email),
                      _buildUserInfoRow(Icons.phone, 'Teléfono', user.phone),
                    ],
                  );
                } else if (state is UserError) {
                  return Center(
                    child: Column(
                      children: [
                        Text(
                          'Error al cargar perfil',
                          style: TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: () {
                            context.read<UserBloc>().add(
                              const LoadUserProfile(),
                            );
                          },
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }
                return const Text('Cargando perfil...');
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Construye una fila de información del usuario
  Widget _buildUserInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Construye la sección de ubicación actual
  Widget _buildLocationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ubicación Actual',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            BlocBuilder<LocationCubit, LocationState>(
              builder: (context, state) {
                if (state is LocationLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is LocationTracking) {
                  final location = state.currentLocation;
                  return Column(
                    children: [
                      _buildLocationInfoRow(
                        Icons.location_on,
                        'Coordenadas',
                        location.coordinatesString,
                      ),
                      _buildLocationInfoRow(
                        Icons.access_time,
                        'Última actualización',
                        _formatDateTime(location.timestamp),
                      ),
                      if (location.accuracy != null)
                        _buildLocationInfoRow(
                          Icons.gps_fixed,
                          'Precisión',
                          '${location.accuracy!.toStringAsFixed(1)} m',
                        ),
                    ],
                  );
                } else if (state is LocationStopped) {
                  return const Text(
                    'Tracking de ubicación detenido',
                    style: TextStyle(color: Colors.orange),
                  );
                } else if (state is LocationError) {
                  return Column(
                    children: [
                      Text(
                        'Error: ${state.message}',
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          context.read<LocationCubit>().getCurrentLocation();
                        },
                        child: const Text('Obtener ubicación'),
                      ),
                    ],
                  );
                }
                return const Text(
                  'Presiona el botón para obtener tu ubicación',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Construye una fila de información de ubicación
  Widget _buildLocationInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blue),
          const SizedBox(width: 8),
          Expanded(child: Text('$label: $value')),
        ],
      ),
    );
  }

  /// Construye la sección de historial de ubicaciones
  Widget _buildLocationHistorySection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historial de Ubicaciones',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            BlocBuilder<LocationCubit, LocationState>(
              builder: (context, state) {
                if (state is LocationTracking &&
                    state.locationHistory.isNotEmpty) {
                  final history = state.locationHistory.take(5).toList();
                  return Column(
                    children:
                        history.map((location) {
                          return ListTile(
                            leading: const Icon(Icons.location_history),
                            title: Text(location.coordinatesString),
                            subtitle: Text(_formatDateTime(location.timestamp)),
                            dense: true,
                          );
                        }).toList(),
                  );
                }
                return const Text('No hay historial de ubicaciones disponible');
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Construye el FAB para control de ubicación
  Widget _buildLocationFAB() {
    return BlocBuilder<LocationCubit, LocationState>(
      builder: (context, state) {
        final isTracking = state is LocationTracking;
        return FloatingActionButton.extended(
          onPressed: () {
            if (isTracking) {
              context.read<LocationCubit>().stopTracking();
            } else {
              context.read<LocationCubit>().startTracking();
            }
          },
          icon: Icon(isTracking ? Icons.stop : Icons.play_arrow),
          label: Text(isTracking ? 'Detener' : 'Iniciar'),
          backgroundColor: isTracking ? Colors.red : Colors.green,
        );
      },
    );
  }

  /// Refresca el perfil de usuario
  void _refreshProfile() {
    context.read<UserBloc>().add(const RefreshUserProfile());
  }

  /// Cierra sesión
  void _logout() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Cerrar Sesión'),
            content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  // Detener tracking si está activo
                  context.read<LocationCubit>().stopTracking();
                  // Cerrar sesión
                  context.read<AuthBloc>().add(const LogoutRequested());
                },
                child: const Text('Cerrar Sesión'),
              ),
            ],
          ),
    );
  }

  /// Formatea fecha y hora
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
