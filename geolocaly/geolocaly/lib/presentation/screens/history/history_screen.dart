import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../blocs/location/location_cubit.dart';
import '../../blocs/location/location_state.dart';
import '../../blocs/history/history_cubit.dart';
import '../../../domain/entities/location_entity.dart';
import '../../../domain/repositories/location_repository.dart';
import '../../../core/di/dependency_injector.dart';
import 'metrics_screen.dart';

/// Pantalla de historial con tabs interno: Lista y Métricas
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy HH:mm:ss');
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Lista'),
            Tab(icon: Icon(Icons.analytics), text: 'Métricas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Primera pestaña: Lista de ubicaciones
          _buildLocationsList(),
          // Segunda pestaña: Métricas dashboard
          BlocProvider(
            create: (context) => HistoryCubit(getIt<LocationRepository>()),
            child: const MetricsScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationsList() {
    return BlocBuilder<LocationCubit, LocationState>(
      builder: (context, state) {
        final locations =
            state is LocationTracking
                ? state.locationHistory
                : <LocationEntity>[];
        final filteredLocations = _getFilteredLocations(locations);

        return Column(
          children: [
            // Barra de búsqueda y controles
            Container(
              padding: const EdgeInsets.all(16.0),
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              child: Column(
                children: [
                  // Campo de búsqueda
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar por fecha...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon:
                          _searchQuery.isNotEmpty
                              ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                              : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  // Estadísticas
                  Row(
                    children: [
                      _buildStatChip(
                        context,
                        Icons.location_on,
                        'Total',
                        '${locations.length}',
                        Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        context,
                        Icons.sync,
                        'Sincronizadas',
                        '${locations.where((l) => !l.pendingSync).length}',
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        context,
                        Icons.schedule,
                        'Pendientes',
                        '${locations.where((l) => l.pendingSync).length}',
                        Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Lista de ubicaciones
            Expanded(
              child:
                  filteredLocations.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                        onRefresh: () async {
                          await context.read<LocationCubit>().syncHistory();
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16.0),
                          itemCount: filteredLocations.length,
                          itemBuilder: (context, index) {
                            final location = filteredLocations[index];
                            return _buildLocationCard(context, location, index);
                          },
                        ),
                      ),
            ),
            // Panel de acciones
            if (locations.isNotEmpty) _buildActionPanel(context, locations),
          ],
        );
      },
    );
  }

  List<LocationEntity> _getFilteredLocations(List<LocationEntity> locations) {
    if (_searchQuery.isEmpty) {
      return locations.reversed.toList(); // Más recientes primero
    }

    return locations
        .where((location) {
          final dateStr =
              _dateFormatter.format(location.timestamp).toLowerCase();
          return dateStr.contains(_searchQuery);
        })
        .toList()
        .reversed
        .toList();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No hay ubicaciones registradas',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Inicia el rastreo de ubicación para ver el historial',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              context.read<LocationCubit>().startTracking();
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Iniciar Rastreo'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    LocationEntity location,
    int index,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: location.pendingSync ? Colors.orange : Colors.green,
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          _dateFormatter.format(location.timestamp),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Lat: ${location.latitude.toStringAsFixed(6)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  size: 16,
                  color: Colors.transparent,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Lng: ${location.longitude.toStringAsFixed(6)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            if (location.accuracy != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.gps_fixed, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Precisión: ${location.accuracy!.toStringAsFixed(1)}m',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: location.pendingSync ? Colors.orange : Colors.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                location.pendingSync ? 'Pendiente' : 'Sincronizado',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (location.pendingSync) ...[
              const SizedBox(height: 4),
              const Icon(Icons.cloud_upload, size: 16, color: Colors.orange),
            ],
          ],
        ),
        onTap: () => _showLocationDetails(context, location),
      ),
    );
  }

  Widget _buildActionPanel(
    BuildContext context,
    List<LocationEntity> locations,
  ) {
    final pendingCount = locations.where((l) => l.pendingSync).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                context.read<LocationCubit>().syncHistory();
              },
              icon: const Icon(Icons.sync),
              label: const Text('Sincronizar Todo'),
            ),
          ),
          if (pendingCount > 0) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Text(
                '$pendingCount pendientes',
                style: const TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showLocationDetails(BuildContext context, LocationEntity location) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Detalles de Ubicación'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow(
                  'Fecha/Hora',
                  _dateFormatter.format(location.timestamp),
                ),
                _buildDetailRow(
                  'Latitud',
                  location.latitude.toStringAsFixed(8),
                ),
                _buildDetailRow(
                  'Longitud',
                  location.longitude.toStringAsFixed(8),
                ),
                if (location.accuracy != null)
                  _buildDetailRow(
                    'Precisión',
                    '${location.accuracy!.toStringAsFixed(2)} metros',
                  ),
                _buildDetailRow(
                  'Estado',
                  location.pendingSync
                      ? 'Pendiente de sincronización'
                      : 'Sincronizado',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
              if (location.pendingSync)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.read<LocationCubit>().syncHistory();
                  },
                  child: const Text('Sincronizar'),
                ),
            ],
          ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
