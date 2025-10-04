import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../blocs/history/history_cubit.dart';
import '../../blocs/history/history_state.dart';
import '../../../domain/entities/location_entity.dart';

/// Pantalla de métricas y dashboard de estadísticas
class MetricsScreen extends StatefulWidget {
  const MetricsScreen({super.key});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    // Configurar animaciones
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    // Cargar métricas y iniciar animaciones
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryCubit>().loadMetrics();
      _fadeController.forward();
      _slideController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          switch (state.runtimeType) {
            case HistoryLoading:
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Calculando métricas...'),
                  ],
                ),
              );

            case HistoryMetricsLoaded:
              final metricsState = state as HistoryMetricsLoaded;
              return _buildMetricsDashboard(context, metricsState);

            case HistoryError:
              final errorState = state as HistoryError;
              return _buildError(context, errorState);

            default:
              return const Center(child: Text('Estado desconocido'));
          }
        },
      ),
    );
  }

  Widget _buildMetricsDashboard(
    BuildContext context,
    HistoryMetricsLoaded state,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        await context.read<HistoryCubit>().loadMetrics();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título
                Text(
                  'Dashboard de Métricas',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                // Cards de métricas principales
                _buildMetricsCards(context, state),
                const SizedBox(height: 24),

                // Gráfico de sincronización
                _buildSyncChart(context, state),
                const SizedBox(height: 24),

                // Gráfico de distancia/tiempo
                _buildDistanceTimeChart(context, state),
                const SizedBox(height: 24),

                // Zona más frecuente
                _buildFrequentZoneCard(context, state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsCards(BuildContext context, HistoryMetricsLoaded state) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildAnimatedMetricCard(
                context,
                'Total Ubicaciones',
                '${state.totalLocations}',
                Icons.location_on,
                Colors.blue,
                0,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAnimatedMetricCard(
                context,
                'Distancia Total',
                '${state.distanceTraveled.toStringAsFixed(2)} km',
                Icons.straighten,
                Colors.green,
                100,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildAnimatedMetricCard(
                context,
                'Tiempo Tracking',
                _formatDuration(state.trackingDuration),
                Icons.access_time,
                Colors.orange,
                200,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAnimatedMetricCard(
                context,
                'Sincronización',
                '${state.syncPercentage.toStringAsFixed(1)}%',
                Icons.sync,
                Colors.purple,
                300,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAnimatedMetricCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    int delayMs,
  ) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 600 + delayMs),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutBack,
      builder: (context, animationValue, child) {
        return Transform.scale(
          scale: animationValue,
          child: AnimatedOpacity(
            duration: Duration(milliseconds: 400 + delayMs),
            opacity: animationValue.clamp(0.0, 1.0),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(icon, size: 32, color: color),
                    const SizedBox(height: 8),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold, color: color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSyncChart(BuildContext context, HistoryMetricsLoaded state) {
    if (state.totalLocations == 0) {
      return const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Card(
        key: const ValueKey('sync_chart'),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estado de Sincronización',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: state.syncedLocations.toDouble(),
                        color: Colors.green,
                        title: 'Sincronizadas\n${state.syncedLocations}',
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        radius: 80,
                      ),
                      PieChartSectionData(
                        value: state.pendingLocations.toDouble(),
                        color: Colors.orange,
                        title: 'Pendientes\n${state.pendingLocations}',
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        radius: 80,
                      ),
                    ],
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDistanceTimeChart(
    BuildContext context,
    HistoryMetricsLoaded state,
  ) {
    if (state.locations.length < 2) {
      return const SizedBox.shrink();
    }

    // Preparar datos para gráfico de línea
    final sortedLocations = List<LocationEntity>.from(state.locations)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final spots = <FlSpot>[];
    double cumulativeDistance = 0.0;

    for (int i = 1; i < sortedLocations.length; i++) {
      final prev = sortedLocations[i - 1];
      final curr = sortedLocations[i];

      // Calcular distancia incremental
      final distance = _calculateHaversineDistance(
        prev.latitude,
        prev.longitude,
        curr.latitude,
        curr.longitude,
      );

      cumulativeDistance += distance;
      spots.add(FlSpot(i.toDouble(), cumulativeDistance));
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Card(
        key: const ValueKey('distance_chart'),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Distancia Acumulada',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: true),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '${value.toStringAsFixed(1)}km',
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: true),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: Colors.blue,
                        barWidth: 3,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: Colors.blue.withOpacity(0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrequentZoneCard(
    BuildContext context,
    HistoryMetricsLoaded state,
  ) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 800),
      opacity: 1.0,
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_city, color: Colors.indigo),
                  const SizedBox(width: 8),
                  Text(
                    'Zona Más Frecuente',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.indigo.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.place, color: Colors.indigo),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        state.frequentZone,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, HistoryError state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 24),
            Text(
              'Error al cargar métricas',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              state.message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                context.read<HistoryCubit>().loadMetrics();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  /// Calcula distancia usando fórmula de Haversine
  double _calculateHaversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371.0; // Radio de la Tierra en kilómetros
    const double pi = 3.141592653589793;

    final double dLat = (lat2 - lat1) * pi / 180;
    final double dLon = (lon2 - lon1) * pi / 180;

    final double a =
        (dLat / 2) * (dLat / 2) +
        (lat1 * pi / 180) * (lat2 * pi / 180) * (dLon / 2) * (dLon / 2);

    final double c = 2 * (a).abs() / (1 + a);

    return earthRadius * c;
  }
}
