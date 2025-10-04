import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/user/user_bloc.dart';
import '../../blocs/user/user_event.dart';
import '../../blocs/user/user_state.dart';
import '../../blocs/location/location_cubit.dart';
import '../../blocs/location/location_state.dart';

/// Pantalla de perfil del usuario
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Cargar perfil del usuario al iniciar
    context.read<UserBloc>().add(const LoadUserProfile());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<UserBloc, UserState>(
        builder: (context, state) {
          switch (state.runtimeType) {
            case UserLoading:
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Cargando perfil...'),
                  ],
                ),
              );

            case UserLoaded:
              final userState = state as UserLoaded;
              return _buildProfile(context, userState);

            case UserError:
              final errorState = state as UserError;
              return _buildError(context, errorState);

            default:
              return const Center(child: Text('Estado desconocido'));
          }
        },
      ),
    );
  }

  Widget _buildProfile(BuildContext context, UserLoaded userState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 32),
          // Avatar del usuario
          const CircleAvatar(
            radius: 60,
            backgroundColor: Colors.blue,
            child: Icon(Icons.person, size: 60, color: Colors.white),
          ),
          const SizedBox(height: 24),
          // Nombre del usuario
          Text(
            userState.user.name,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          // Información del usuario
          _buildInfoCard(context, 'Información Personal', [
            _InfoTile(
              icon: Icons.email,
              title: 'Correo Electrónico',
              subtitle: userState.user.email,
            ),
            _InfoTile(
              icon: Icons.phone,
              title: 'Teléfono',
              subtitle: userState.user.phone,
            ),
            _InfoTile(
              icon: Icons.person_outline,
              title: 'ID de Usuario',
              subtitle: userState.user.id,
            ),
          ]),
          const SizedBox(height: 24),
          // Estadísticas de ubicación
          BlocBuilder<LocationCubit, LocationState>(
            builder: (context, locationState) {
              int locationCount = 0;
              String lastSync = 'Pendiente';

              if (locationState is LocationTracking) {
                locationCount = locationState.locationHistory.length;
                if (locationState.locationHistory.isNotEmpty) {
                  final lastLocation = locationState.locationHistory.last;
                  lastSync =
                      '${lastLocation.timestamp.day}/${lastLocation.timestamp.month}/${lastLocation.timestamp.year} ${lastLocation.timestamp.hour}:${lastLocation.timestamp.minute.toString().padLeft(2, '0')}';
                }
              }

              return _buildInfoCard(context, 'Estadísticas', [
                _InfoTile(
                  icon: Icons.location_on,
                  title: 'Ubicaciones Registradas',
                  subtitle: locationCount.toString(),
                ),
                _InfoTile(
                  icon: Icons.sync,
                  title: 'Última Sincronización',
                  subtitle: lastSync,
                ),
              ]);
            },
          ),
          const SizedBox(height: 24),
          // Configuración
          _buildInfoCard(context, 'Configuración', [
            _InfoTile(
              icon: Icons.notifications_outlined,
              title: 'Notificaciones',
              subtitle: 'Gestionar notificaciones de la app',
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.of(context).pushNamed('/notification-settings');
              },
            ),
          ]),
          const SizedBox(height: 32),
          // Botón de recarga
          ElevatedButton.icon(
            onPressed: () {
              context.read<UserBloc>().add(const LoadUserProfile());
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar Perfil'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, UserError errorState) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 24),
            Text(
              'Error al cargar perfil',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              errorState.message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                context.read<UserBloc>().add(const LoadUserProfile());
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(200, 48)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context,
    String title,
    List<_InfoTile> items,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: InkWell(
                  onTap: item.onTap,
                  borderRadius: BorderRadius.circular(8.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 4.0,
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, color: Colors.grey.shade600),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.subtitle,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        if (item.trailing != null) item.trailing!,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });
}
