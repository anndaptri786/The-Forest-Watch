import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../data/sensors_providers.dart';
import '../domain/sensor_device.dart';
import 'sensor_chart.dart';
import 'sensor_ui.dart';

/// Detail satu menara: telemetri terbaru, grafik tren, dan riwayat bacaan.
class SensorDetailPage extends ConsumerWidget {
  const SensorDetailPage({super.key, required this.sensorId});

  final String sensorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(sensorDetailProvider(sensorId));
    final readingsAsync = ref.watch(sensorReadingsProvider(sensorId));
    final p = context.palette;

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Sensor $sensorId',
            titleSize: 20,
          ),
          Expanded(
            child: detail.when(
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
                            : 'Gagal memuat detail sensor.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          ref.invalidate(sensorDetailProvider(sensorId));
                          ref.invalidate(sensorReadingsProvider(sensorId));
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (sensor) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(sensorDetailProvider(sensorId));
                  ref.invalidate(sensorReadingsProvider(sensorId));
                  await ref.read(sensorDetailProvider(sensorId).future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _Header(sensor: sensor),
                    const SizedBox(height: 16),
                    readingsAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Grafik belum tersedia.'),
                      data: (readings) => _Charts(readings: readings),
                    ),
                    const SizedBox(height: 12),
                    if (sensor.latestReading != null)
                      _LatestMetrics(reading: sensor.latestReading!),
                    const SizedBox(height: 14),
                    readingsAsync.maybeWhen(
                      data: (readings) => _ReadingHistory(readings: readings),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.sensor});

  final SensorDevice sensor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = sensor.status.color(context);
    final soft = sensor.status.softColor(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(sensor.status.icon, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sensor.name,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${sensor.sensorId} • ${sensor.status.label}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(sensor.conservationArea, style: theme.textTheme.bodySmall),
                if (sensor.lastSeen != null)
                  Text(
                    'Terakhir aktif: '
                    '${AppFormatters.dateTimeId(sensor.lastSeen!)}',
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ),
          ),
          if (sensor.batteryPct != null)
            Column(
              children: [
                Icon(
                  sensor.batteryPct! < 20
                      ? Icons.battery_alert_outlined
                      : Icons.battery_std,
                  color: sensor.batteryPct! < 20 ? p.critText : p.secondary,
                ),
                const SizedBox(height: 2),
                Text(
                  '${sensor.batteryPct!.toStringAsFixed(0)}%',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Charts extends StatelessWidget {
  const _Charts({required this.readings});

  final List<SensorReading> readings;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final temperatures = readings.map((r) => r.temperatureC).toList();
    final pm25 = readings.map((r) => r.pm25Ugm3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChartCard(
          title: 'Suhu menara',
          subtitle: 'Ambang alert 60°C',
          value: temperatures.isEmpty
              ? '-'
              : '${temperatures.last.toStringAsFixed(1)}°C',
          color: p.critText,
          values: temperatures,
          threshold: 60,
        ),
        const SizedBox(height: 10),
        _ChartCard(
          title: 'Partikulat PM2.5',
          subtitle: 'Ambang alert 150 µg/m³',
          value: pm25.isEmpty
              ? '-'
              : '${pm25.last.toStringAsFixed(0)} µg/m³',
          color: p.warnText,
          values: pm25,
          threshold: 150,
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.color,
    required this.values,
    required this.threshold,
  });

  final String title;
  final String subtitle;
  final String value;
  final Color color;
  final List<double> values;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MetricLineChart(
              values: values,
              color: color,
              threshold: threshold,
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestMetrics extends StatelessWidget {
  const _LatestMetrics({required this.reading});

  final SensorReading reading;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _MetricChip(
          icon: Icons.thermostat,
          label: 'Suhu',
          value: '${reading.temperatureC.toStringAsFixed(1)}°C',
          alert: reading.temperatureC >= 60,
        ),
        _MetricChip(
          icon: Icons.water_drop_outlined,
          label: 'Kelembapan',
          value: '${reading.humidityPct.toStringAsFixed(0)}%',
        ),
        _MetricChip(
          icon: Icons.air,
          label: 'PM2.5',
          value: '${reading.pm25Ugm3.toStringAsFixed(0)} µg/m³',
          alert: reading.pm25Ugm3 >= 150,
        ),
        _MetricChip(
          icon: Icons.cyclone,
          label: 'Angin',
          value: '${reading.windSpeedKmh.toStringAsFixed(1)} km/j',
        ),
        if (reading.smokeIndex != null)
          _MetricChip(
            icon: Icons.smoking_rooms_outlined,
            label: 'Asap',
            value: reading.smokeIndex!.toStringAsFixed(0),
            alert: reading.smokeIndex! >= 80,
          ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
    this.alert = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = alert ? p.critText : p.brandText;
    final background = alert ? p.critSoft : p.brandSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: p.secondary,
                      fontSize: 10.5,
                    ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadingHistory extends StatelessWidget {
  const _ReadingHistory({required this.readings});

  final List<SensorReading> readings;

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const Text('Belum ada riwayat bacaan.');
    }
    final recent = readings.reversed.take(12).toList();
    final p = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat bacaan terakhir',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            for (final reading in recent)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.sensors, size: 18, color: p.tertiary),
                title: Text(
                  '${reading.temperatureC.toStringAsFixed(1)}°C · '
                  'PM2.5 ${reading.pm25Ugm3.toStringAsFixed(0)} · '
                  '${reading.humidityPct.toStringAsFixed(0)}% RH',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                subtitle: Text(
                  AppFormatters.dateTimeId(reading.recordedAt),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
