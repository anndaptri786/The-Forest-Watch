import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/server_status.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/local_cache_service.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../dispatch/data/dispatch_providers.dart';
import '../../dispatch/domain/dispatch_task.dart';
import '../../dispatch/presentation/dispatch_ui.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../reports/presentation/reports_history_providers.dart';
import '../data/hotspots_providers.dart';
import '../domain/dashboard_summary.dart';
import '../domain/hotspot.dart';
import 'risk_ui.dart';

/// Beranda: ringkasan pemantauan + daftar hotspot terbaru.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    await ref.read(serverStatusProvider.notifier).checkNow();
    ref.invalidate(hotspotsProvider);
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(lastCacheSyncProvider);
    try {
      final engine = await ref.read(syncEngineProvider.future);
      await engine.flush(force: true);
    } catch (_) {
      // Sinkronisasi bersifat best-effort; daftar tetap dimuat ulang.
    }
    await ref.read(hotspotsProvider.future);
  }

  void _openTab(BuildContext context, CleanTab tab) {
    switch (tab) {
      case CleanTab.home:
        context.go(AppRoutes.home);
      case CleanTab.report:
        context.push(AppRoutes.reportWizard);
      case CleanTab.dispatch:
        context.go(AppRoutes.dispatches);
      case CleanTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hotspots = ref.watch(hotspotsProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final filter = ref.watch(hotspotFilterProvider);
    final pendingCount = ref.watch(pendingReportsCountProvider).value ?? 0;
    final online = ref.watch(connectivityStatusProvider).value;
    final server = ref.watch(serverStatusProvider);
    final auth = ref.watch(authControllerProvider);
    final lastSync = ref.watch(lastCacheSyncProvider).value;
    final offline = online == false || server.isOffline;
    final activeTasks = ref.watch(activeDispatchesProvider).value ?? const [];
    final activeTask = activeTasks.isEmpty ? null : activeTasks.first;
    final taskCount = ref.watch(activeDispatchCountProvider);
    final ranger = auth.ranger;
    final p = context.palette;
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.landscape,
            height: 176,
            title: 'Beranda',
            subtitle: ranger == null
                ? 'Pemantauan hotspot hutan'
                : '${ranger.fullName} • ${ranger.squadNumber}',
            trailing: [
              IconButton(
                tooltip: 'Sensor IoT',
                onPressed: () => context.push(AppRoutes.sensors),
                icon: const Icon(Icons.sensors, size: 22),
                color: p.heroText,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Riwayat laporan',
                onPressed: () => context.push(AppRoutes.reportsHistory),
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  backgroundColor: p.critFill,
                  textColor: Colors.white,
                  child: Icon(Icons.history, size: 22, color: p.heroText),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
              if (ranger != null) ...[
                const SizedBox(width: 10),
                InitialsAvatar(name: ranger.fullName),
              ],
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  summary.maybeWhen(
                    data: (data) => _SummaryCard(summary: data),
                    orElse: () => const SizedBox.shrink(),
                  ),
                  if (pendingCount > 0) ...[
                    const SizedBox(height: 12),
                    _PendingSyncBanner(count: pendingCount),
                  ],
                  if (activeTask != null) ...[
                    const SizedBox(height: 12),
                    _DispatchBanner(task: activeTask),
                  ],
                  if (offline) ...[
                    const SizedBox(height: 12),
                    _OfflineNotice(lastSyncedAt: lastSync),
                  ],
                  if (auth.isLocalOnly && server.isOnline) ...[
                    const SizedBox(height: 12),
                    const _LocalModeBanner(),
                  ],
                  const SizedBox(height: 20),
                  Text('Hotspot terdekat', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _FilterChips(
                    selected: filter,
                    onSelected: (value) =>
                        ref.read(hotspotFilterProvider.notifier).set(value),
                  ),
                  const SizedBox(height: 10),
                  hotspots.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _ErrorBox(
                      message: error is ApiException
                          ? error.message
                          : 'Gagal memuat daftar hotspot.',
                      onRetry: () => ref.invalidate(hotspotsProvider),
                    ),
                    data: (items) => items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 44),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 44,
                                  color: p.tertiary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Tidak ada hotspot untuk filter ini.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: [
                              for (final hotspot in items)
                                _HotspotTile(hotspot: hotspot),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CleanBottomNav(
        active: CleanTab.home,
        role: ranger?.role ?? 'ranger',
        taskBadge: taskCount,
        onTap: (tab) => _openTab(context, tab),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Pemantauan',
              style: TextStyle(
                color: p.labelColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.66,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _Metric(
                  value: '${summary.criticalAlerts}',
                  label: 'Kritis',
                  color: p.critText,
                ),
                _Metric(
                  value: '${summary.warningAlerts}',
                  label: 'Waspada',
                  color: p.warnText,
                ),
                _Metric(
                  value: '${summary.lowMonitoring}',
                  label: 'Pantau',
                  color: p.okText,
                ),
                _Metric(
                  value: '${summary.pendingGroundChecks}',
                  label: 'Ground-check',
                  color: p.text,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingSyncBanner extends ConsumerWidget {
  const _PendingSyncBanner({required this.count});

  final int count;

  Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final engine = await ref.read(syncEngineProvider.future);
    await engine.flush(force: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sinkronisasi laporan dijalankan.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: p.warnSoft,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.reportsHistory),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              Icon(Icons.cloud_upload_outlined, color: p.warnText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$count laporan menunggu sinkronisasi',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: p.warnText,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _syncNow(context, ref),
                style: TextButton.styleFrom(foregroundColor: p.warnText),
                child: const Text('Sinkronkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DispatchBanner extends StatelessWidget {
  const _DispatchBanner({required this.task});

  final DispatchTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = task.status.color(context);
    final soft = task.status.softColor(context);
    return Material(
      color: soft,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.dispatchDetail(task.dispatchId)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(task.status.icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tugas ground-check • ${task.hotspotId}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.deadlineAt == null
                          ? task.status.label
                          : '${task.status.label} • deadline '
                                '${AppFormatters.timeId(task.deadlineAt!)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({this.lastSyncedAt});

  final DateTime? lastSyncedAt;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final last = lastSyncedAt;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.warnSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off, color: p.warnText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              last == null
                  ? 'Mode offline — data lokal dipakai. Laporan baru '
                        'disimpan di perangkat dan dikirim otomatis saat '
                        'server posko aktif.'
                  : 'Mode offline — data lokal terakhir '
                        '${AppFormatters.dateTimeId(last)}. Laporan baru '
                        'disimpan di perangkat dan dikirim otomatis saat '
                        'server posko aktif.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.warnText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocalModeBanner extends ConsumerWidget {
  const _LocalModeBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: p.brandSoft,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ref.read(authControllerProvider.notifier).signOut(),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(Icons.login, color: p.brandText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode Lapangan — server posko terdeteksi. Ketuk untuk '
                  'masuk dan sinkronkan data.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.brandText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.secondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final RiskLevel? selected;
  final ValueChanged<RiskLevel?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(null, 'Semua'),
          _chip(RiskLevel.critical, 'Kritis'),
          _chip(RiskLevel.warning, 'Waspada'),
          _chip(RiskLevel.low, 'Pantau'),
        ],
      ),
    );
  }

  Widget _chip(RiskLevel? value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}

class _HotspotTile extends StatelessWidget {
  const _HotspotTile({required this.hotspot});

  final Hotspot hotspot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = hotspot.riskLevel.color(context);
    final soft = hotspot.riskLevel.softColor(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          onTap: () =>
              context.push(AppRoutes.incidentDetail(hotspot.hotspotId)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.local_fire_department,
                    color: color,
                    size: 22,
                  ),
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
                              hotspot.hotspotId,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SoftBadge(
                            label: hotspot.riskLevel.label,
                            foreground: color,
                            background: soft,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFormatters.coordinate(
                          hotspot.latitude,
                          hotspot.longitude,
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${hotspot.conservationArea ?? 'Di luar kawasan'} • '
                        '${AppFormatters.dateTimeId(hotspot.acquiredAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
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

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(Icons.cloud_off, size: 44, color: context.palette.tertiary),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
