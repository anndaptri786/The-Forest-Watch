import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../data/sensors_providers.dart';
import '../domain/sensor_device.dart';
import 'sensor_ui.dart';

/// Daftar menara sensor IoT (Fase 3).
class SensorsPage extends ConsumerWidget {
  const SensorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sensorsAsync = ref.watch(sensorsProvider);
    final p = context.palette;

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Sensor IoT',
            trailing: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: () => ref.invalidate(sensorsProvider),
                icon: const Icon(Icons.refresh, size: 22),
                color: p.heroText,
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 36, height: 36),
              ),
            ],
          ),
          Expanded(
            child: sensorsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sensors_off, size: 44, color: p.tertiary),
                      const SizedBox(height: 12),
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Gagal memuat data sensor.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(sensorsProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (sensors) {
                if (sensors.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sensors_off, size: 44, color: p.tertiary),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada menara sensor terdaftar di kawasan ini.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final alerts = sensors
                    .where((sensor) => sensor.status == SensorStatus.alert)
                    .length;
                final online = sensors
                    .where((sensor) => sensor.status == SensorStatus.online)
                    .length;
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(sensorsProvider);
                    await ref.read(sensorsProvider.future);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    children: [
                      _SummaryBar(
                        total: sensors.length,
                        online: online,
                        alerts: alerts,
                      ),
                      const SizedBox(height: 14),
                      for (final sensor in sensors)
                        _SensorTile(sensor: sensor),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.total,
    required this.online,
    required this.alerts,
  });

  final int total;
  final int online;
  final int alerts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: IntrinsicHeight(
          child: Row(
            children: [
              _SummaryMetric(
                value: '$total',
                label: 'Menara',
                color: p.text,
              ),
              VerticalDivider(width: 24, color: p.sep),
              _SummaryMetric(
                value: '$online',
                label: 'Online',
                color: p.okText,
              ),
              VerticalDivider(width: 24, color: p.sep),
              _SummaryMetric(
                value: '$alerts',
                label: 'Alert',
                color: alerts > 0 ? p.critText : p.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: p.secondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SensorTile extends StatelessWidget {
  const _SensorTile({required this.sensor});

  final SensorDevice sensor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final statusColor = sensor.status.color(context);
    final statusSoft = sensor.status.softColor(context);
    final reading = sensor.latestReading;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          onTap: () => context.push(AppRoutes.sensorDetail(sensor.sensorId)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(sensor.status.icon, color: statusColor, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sensor.name,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          SoftBadge(
                            label: sensor.status.label,
                            foreground: statusColor,
                            background: statusSoft,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sensor.sensorId,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.tertiary,
                        ),
                      ),
                      if (reading != null) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            _ReadingChip(
                              icon: Icons.thermostat,
                              text:
                                  '${reading.temperatureC.toStringAsFixed(1)}°C',
                              color: reading.temperatureC >= 60
                                  ? p.critText
                                  : p.secondary,
                            ),
                            _ReadingChip(
                              icon: Icons.air,
                              text:
                                  'PM2.5 ${reading.pm25Ugm3.toStringAsFixed(0)}',
                              color: reading.pm25Ugm3 >= 150
                                  ? p.critText
                                  : p.secondary,
                            ),
                            _ReadingChip(
                              icon: Icons.battery_std,
                              text:
                                  '${reading.batteryPct.toStringAsFixed(0)}%',
                              color: p.secondary,
                            ),
                          ],
                        ),
                      ],
                      if (sensor.lastSeen != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Terakhir: '
                          '${AppFormatters.dateTimeId(sensor.lastSeen!)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.tertiary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: p.tertiary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadingChip extends StatelessWidget {
  const _ReadingChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
