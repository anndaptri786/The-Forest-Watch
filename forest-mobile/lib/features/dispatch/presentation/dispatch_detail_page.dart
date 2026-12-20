import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/domain/ranger_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/risk_ui.dart';
import '../data/dispatch_providers.dart';
import '../data/dispatch_queue.dart';
import '../domain/dispatch_task.dart';
import 'dispatch_ui.dart';

/// Detail tugas dispatch + aksi ranger (terima, tolak, jalan, selesai).
class DispatchDetailPage extends ConsumerStatefulWidget {
  const DispatchDetailPage({super.key, required this.dispatchId});

  final String dispatchId;

  @override
  ConsumerState<DispatchDetailPage> createState() => _DispatchDetailPageState();
}

class _DispatchDetailPageState extends ConsumerState<DispatchDetailPage> {
  bool _busy = false;

  Future<void> _run(Future<DispatchTask> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      final queue = await ref.read(dispatchQueueProvider.future);
      final pending = await queue.pending();
      final queued = pending.any(
        (item) => item.dispatchId == widget.dispatchId,
      );
      ref.invalidate(dispatchDetailProvider(widget.dispatchId));
      ref.invalidate(dispatchListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            queued
                ? 'Server tidak terjangkau. Perubahan disimpan dan dikirim '
                      'otomatis saat server posko aktif.'
                : 'Status tugas diperbarui.',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal memperbarui tugas.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReport(DispatchTask task) async {
    await context.push('${AppRoutes.reportWizard}?hotspotId=${task.hotspotId}');
    ref.invalidate(dispatchDetailProvider(widget.dispatchId));
    ref.invalidate(dispatchListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(dispatchDetailProvider(widget.dispatchId));
    final ranger = ref.watch(authControllerProvider).ranger;
    final isAdmin = ranger?.isAdmin ?? false;
    final isRanger = ranger?.isRanger ?? false;
    final canCancel = ranger?.canCoordinateDispatch ?? false;
    final p = context.palette;

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Tugas ${widget.dispatchId}',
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
                      Icon(Icons.cloud_off, size: 44, color: p.tertiary),
                      const SizedBox(height: 12),
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Gagal memuat detail tugas.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(
                          dispatchDetailProvider(widget.dispatchId),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (task) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(dispatchDetailProvider(widget.dispatchId));
                  await ref.read(
                    dispatchDetailProvider(widget.dispatchId).future,
                  );
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _StatusHeader(task: task),
                    const SizedBox(height: 14),
                    _InfoCard(task: task),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => context.push(
                          AppRoutes.incidentDetail(task.hotspotId),
                        ),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Lihat detail insiden'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Ranger: aksi lapangan untuk tugasnya sendiri.
                    // Admin (superuser): aksi lapangan + batalkan.
                    // Operator: hanya batalkan tugas aktif.
                    if (isRanger || isAdmin) _buildRangerActions(task),
                    if (canCancel && task.isActive) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => ref
                                    .read(dispatchRepositoryProvider)
                                    .cancel(task.dispatchId),
                              ),
                        icon: const Icon(Icons.block_outlined),
                        label: const Text('Batalkan tugas'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangerActions(DispatchTask task) {
    if (_busy) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: CircularProgressIndicator(),
        ),
      );
    }
    final repository = ref.read(dispatchRepositoryProvider);
    final p = context.palette;
    switch (task.status) {
      case DispatchStatus.pending:
        return Column(
          children: [
            FilledButton.icon(
              onPressed: () => _run(() => repository.accept(task.dispatchId)),
              icon: const Icon(Icons.task_alt),
              label: const Text('Terima Tugas'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _run(() => repository.decline(task.dispatchId)),
              icon: const Icon(Icons.close),
              label: const Text('Tolak Tugas'),
            ),
          ],
        );
      case DispatchStatus.accepted:
        return Column(
          children: [
            FilledButton.icon(
              onPressed: () => _run(() => repository.enRoute(task.dispatchId)),
              icon: const Icon(Icons.directions_walk),
              label: const Text('Mulai Perjalanan'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _openReport(task),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Buat Laporan Ground-Check'),
            ),
          ],
        );
      case DispatchStatus.enRoute:
        return Column(
          children: [
            FilledButton.icon(
              onPressed: () => _openReport(task),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Laporkan & Selesaikan'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _run(() => repository.complete(task.dispatchId)),
              icon: const Icon(Icons.check),
              label: const Text('Tandai Selesai'),
            ),
          ],
        );
      case DispatchStatus.completed:
        return _ClosedNotice(
          icon: Icons.check_circle_outline,
          color: p.okText,
          background: p.okSoft,
          message: 'Tugas selesai. Terima kasih atas ground-check Anda.',
        );
      case DispatchStatus.declined:
        return _ClosedNotice(
          icon: Icons.cancel_outlined,
          color: p.critText,
          background: p.critSoft,
          message: 'Tugas ditolak dan dikembalikan ke Pusdalops.',
        );
      case DispatchStatus.cancelled:
        return _ClosedNotice(
          icon: Icons.block_outlined,
          color: p.tertiary,
          background: p.surfaceAlt,
          message: 'Tugas dibatalkan oleh Pusdalops.',
        );
    }
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.task});

  final DispatchTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = task.status.color(context);
    final soft = task.status.softColor(context);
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
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Icon(task.status.icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.status.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Prioritas ${task.priority.label} • ${task.dispatchId}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (task.isOverdue)
            Icon(Icons.warning_amber_rounded, color: p.critText, size: 22),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.task});

  final DispatchTask task;

  List<_InfoData> _entries() => [
    _InfoData(
      icon: Icons.local_fire_department_outlined,
      label: 'Hotspot',
      value: task.hotspotId,
    ),
    _InfoData(
      icon: Icons.forest_outlined,
      label: 'Kawasan',
      value: task.conservationArea ?? 'Di luar kawasan konservasi',
    ),
    _InfoData(
      icon: Icons.pin_drop_outlined,
      label: 'Koordinat',
      value: AppFormatters.coordinate(
        task.hotspotLatitude,
        task.hotspotLongitude,
      ),
    ),
    _InfoData(
      icon: Icons.person_outline,
      label: 'Ranger',
      value: '${task.rangerName} • ${task.squadNumber}',
    ),
    if (task.distanceFromBaseKm != null)
      _InfoData(
        icon: Icons.route_outlined,
        label: 'Jarak dari posko',
        value: '${task.distanceFromBaseKm!.toStringAsFixed(1)} km',
      ),
    if (task.deadlineAt != null)
      _InfoData(
        icon: Icons.timer_outlined,
        label: 'Deadline ground-check',
        value: AppFormatters.dateTimeId(task.deadlineAt!),
      ),
    _InfoData(
      icon: Icons.source_outlined,
      label: 'Sumber tugas',
      value: task.source == 'AUTO'
          ? 'Otomatis dari hotspot kritis'
          : 'Dispatch manual Pusdalops',
    ),
    if (task.notes != null && task.notes!.trim().isNotEmpty)
      _InfoData(
        icon: Icons.notes_outlined,
        label: 'Catatan',
        value: task.notes!,
      ),
    if (task.reportId != null)
      _InfoData(
        icon: Icons.description_outlined,
        label: 'Laporan terkait',
        value: task.reportId!,
      ),
    _InfoData(
      icon: Icons.schedule_outlined,
      label: 'Ditugaskan',
      value: AppFormatters.dateTimeId(task.assignedAt),
    ),
    if (task.acceptedAt != null)
      _InfoData(
        icon: Icons.task_alt,
        label: 'Diterima',
        value: AppFormatters.dateTimeId(task.acceptedAt!),
      ),
    if (task.completedAt != null)
      _InfoData(
        icon: Icons.check_circle_outline,
        label: 'Selesai',
        value: AppFormatters.dateTimeId(task.completedAt!),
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

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.entry});

  final _InfoData entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(entry.icon, size: 20, color: context.palette.brandText),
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

class _ClosedNotice extends StatelessWidget {
  const _ClosedNotice({
    required this.icon,
    required this.color,
    required this.background,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
