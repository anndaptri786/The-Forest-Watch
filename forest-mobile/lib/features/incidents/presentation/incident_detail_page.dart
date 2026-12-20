import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../home/data/hotspots_providers.dart';
import '../../home/domain/hotspot.dart';
import '../../home/presentation/risk_ui.dart';
import '../../prediction/presentation/prediction_section.dart';

/// Detail satu hotspot/insiden + CTA pelaporan ground-check.
class IncidentDetailPage extends ConsumerWidget {
  const IncidentDetailPage({super.key, required this.hotspotId});

  final String hotspotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(hotspotDetailProvider(hotspotId));

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Insiden $hotspotId',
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
                      Icon(
                        Icons.cloud_off,
                        size: 44,
                        color: context.palette.tertiary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Gagal memuat detail insiden.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(
                          hotspotDetailProvider(hotspotId),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (hotspot) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(hotspotDetailProvider(hotspotId));
                  await ref.read(hotspotDetailProvider(hotspotId).future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _RiskHeader(hotspot: hotspot),
                    const SizedBox(height: 16),
                    _InfoCard(hotspot: hotspot),
                    const SizedBox(height: 16),
                    PredictionSection(hotspot: hotspot),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => context.push(
                        '${AppRoutes.reportWizard}'
                        '?hotspotId=${hotspot.hotspotId}',
                      ),
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('Buat Laporan Ground-Check'),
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.hotspot});

  final Hotspot hotspot;

  List<_InfoData> _entries() => [
        _InfoData(
          icon: Icons.local_fire_department_outlined,
          label: 'Aksi disarankan',
          value: actionLabel(hotspot.actionRequired),
        ),
        _InfoData(
          icon: Icons.pin_drop_outlined,
          label: 'Koordinat',
          value: AppFormatters.coordinate(
            hotspot.latitude,
            hotspot.longitude,
          ),
        ),
        _InfoData(
          icon: Icons.forest_outlined,
          label: 'Kawasan',
          value: hotspot.isInsideGeofence
              ? (hotspot.conservationArea ??
                  'Di dalam kawasan konservasi')
              : 'Di luar kawasan konservasi',
        ),
        _InfoData(
          icon: Icons.thermostat_outlined,
          label: 'Kecerahan',
          value: '${hotspot.brightness.toStringAsFixed(1)} K',
        ),
        _InfoData(
          icon: Icons.verified_outlined,
          label: 'Kepercayaan deteksi',
          value: '${hotspot.confidence.toStringAsFixed(0)}%',
        ),
        _InfoData(
          icon: Icons.satellite_alt_outlined,
          label: 'Sumber satelit',
          value: hotspot.satelliteSource,
        ),
        _InfoData(
          icon: Icons.schedule_outlined,
          label: 'Waktu akuisisi',
          value: AppFormatters.dateTimeId(hotspot.acquiredAt),
        ),
        _InfoData(
          icon: Icons.notifications_active_outlined,
          label: 'Status alert',
          value: hotspot.alertDispatched
              ? 'Alert sudah dikirim ke pusdalops'
              : 'Belum ada alert terkirim',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              _InfoTile(entry: entries[i]),
              if (i < entries.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoData {
  const _InfoData({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _RiskHeader extends StatelessWidget {
  const _RiskHeader({required this.hotspot});

  final Hotspot hotspot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = hotspot.riskLevel.color(context);
    final soft = hotspot.riskLevel.softColor(context);
    final fill = hotspot.riskLevel.fillColor(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 44,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Risiko ${hotspot.riskLevel.label}',
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hotspot.isInsideGeofence
                      ? 'Di dalam kawasan konservasi'
                      : 'Di luar kawasan konservasi',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(Icons.local_fire_department, color: color, size: 30),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.entry});

  final _InfoData entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(entry.icon, size: 20, color: p.brandText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.label, style: theme.textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(
                  entry.value,
                  style: theme.textTheme.bodyMedium?.copyWith(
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
}
