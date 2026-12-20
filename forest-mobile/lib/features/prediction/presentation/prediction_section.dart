import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/domain/hotspot.dart';
import '../data/prediction_providers.dart';
import '../domain/spread_prediction.dart';
import 'spread_map.dart';

/// Bagian "Prediksi Sebaran Api" pada detail insiden (Fase 3).
class PredictionSection extends ConsumerStatefulWidget {
  const PredictionSection({super.key, required this.hotspot});

  final Hotspot hotspot;

  @override
  ConsumerState<PredictionSection> createState() => _PredictionSectionState();
}

class _PredictionSectionState extends ConsumerState<PredictionSection> {
  int _selectedMinutes = 120;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(spreadPredictionProvider(widget.hotspot.hotspotId));
    final theme = Theme.of(context);
    final p = context.palette;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Menjalankan model prediksi sebaran...'),
              ],
            ),
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.insights_outlined, color: p.warnText),
                  const SizedBox(width: 8),
                  Text(
                    'Prediksi Sebaran Api',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                error is ApiException
                    ? error.message
                    : 'Prediksi belum tersedia untuk insiden ini.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => ref.invalidate(
                  spreadPredictionProvider(widget.hotspot.hotspotId),
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
          data: (prediction) {
            final horizon = prediction.horizonFor(_selectedMinutes) ??
                (prediction.horizons.isEmpty
                    ? null
                    : prediction.horizons.last);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights, color: p.warnText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Prediksi Sebaran Api',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.warnSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${prediction.modelName} v${prediction.modelVersion}',
                        style: TextStyle(
                          color: p.warnText,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  prediction.summary,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                if (prediction.horizons.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final item in prediction.horizons)
                        ChoiceChip(
                          label: Text(item.label),
                          selected: item.minutes == _selectedMinutes,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(
                            () => _selectedMinutes = item.minutes,
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
                SpreadMap(
                  hotspot: widget.hotspot,
                  prediction: prediction,
                  selectedMinutes: _selectedMinutes,
                ),
                if (horizon != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Metric(
                        label: 'Luas terdampak',
                        value: '${horizon.areaHa.toStringAsFixed(1)} ha',
                      ),
                      _Metric(
                        label: 'Jarak sebaran',
                        value:
                            '${horizon.headDistanceM.toStringAsFixed(0)} m',
                      ),
                      _Metric(
                        label: 'Laju',
                        value:
                            '${horizon.spreadRateMPerMin.toStringAsFixed(1)} m/mnt',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _WeatherRow(weather: prediction.weather),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: prediction.confidence,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(999),
                          backgroundColor: p.sep,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Keyakinan ${(prediction.confidence * 100).toStringAsFixed(0)}%',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Arah sebaran: ${prediction.spreadDirectionLabel} • '
                    'Model heuristik elips (angin, kelembapan, hujan). '
                    'Bukan pengganti penilaian lapangan.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.secondary,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WeatherRow extends StatelessWidget {
  const _WeatherRow({required this.weather});

  final WeatherSnapshot weather;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Row(
      children: [
        Icon(Icons.air, size: 16, color: p.brandText),
        const SizedBox(width: 4),
        Text(
          '${weather.windSpeedKmh.toStringAsFixed(0)} km/j dari '
          '${weather.windDirectionLabel}',
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(width: 12),
        Icon(Icons.water_drop_outlined, size: 16, color: p.brandText),
        const SizedBox(width: 4),
        Text(
          '${weather.humidityPct.toStringAsFixed(0)}% RH',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall,
          ),
          Text(
            value,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
