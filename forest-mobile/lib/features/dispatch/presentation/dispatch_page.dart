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
import '../domain/dispatch_task.dart';
import 'create_dispatch_sheet.dart';
import 'dispatch_ui.dart';

enum _DispatchFilter {
  active('Aktif'),
  done('Selesai'),
  all('Semua');

  const _DispatchFilter(this.label);

  final String label;

  bool matches(DispatchTask task) => switch (this) {
    _DispatchFilter.active => task.isActive,
    _DispatchFilter.done => !task.isActive,
    _DispatchFilter.all => true,
  };
}

/// Daftar tugas ground-check ranger (Fase 2 — Modul Dispatching).
class DispatchPage extends ConsumerStatefulWidget {
  const DispatchPage({super.key});

  @override
  ConsumerState<DispatchPage> createState() => _DispatchPageState();
}

class _DispatchPageState extends ConsumerState<DispatchPage> {
  _DispatchFilter _filter = _DispatchFilter.active;
  String? _cancellingId;

  Future<void> _refresh() async {
    ref.invalidate(dispatchListProvider);
    await ref.read(dispatchListProvider.future);
  }

  Future<void> _cancelTask(DispatchTask task) async {
    if (_cancellingId != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan tugas?'),
        content: Text(
          'Tugas ${task.dispatchId} untuk hotspot ${task.hotspotId} akan '
          'dibatalkan dan ranger mendapat notifikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.critFill,
              foregroundColor: Colors.white,
            ),
            child: const Text('Batalkan tugas'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancellingId = task.dispatchId);
    try {
      await ref.read(dispatchRepositoryProvider).cancel(task.dispatchId);
      ref.invalidate(dispatchListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas dispatch dibatalkan.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal membatalkan tugas.')));
    } finally {
      if (mounted) setState(() => _cancellingId = null);
    }
  }

  Future<void> _createDispatch() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const CreateDispatchSheet(),
    );
    if (created == true) {
      ref.invalidate(dispatchListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tugas dispatch dibuat.')));
    }
  }

  void _openTab(CleanTab tab) {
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
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(dispatchListProvider);
    final ranger = ref.watch(authControllerProvider).ranger;
    final isSupervisor = ranger?.canCoordinateDispatch ?? false;
    final p = context.palette;

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            title: isSupervisor ? 'Dispatch Pusdalops' : 'Tugas Saya',
            subtitle: isSupervisor && ranger != null
                ? '${ranger.fullName} • ${ranger.roleShortLabel}'
                : null,
            trailing: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh, size: 22),
                color: p.heroText,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
            ],
          ),
          Expanded(
            child: tasksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                message: error is ApiException
                    ? error.message
                    : 'Gagal memuat tugas dispatch.',
                onRetry: () => ref.invalidate(dispatchListProvider),
              ),
              data: (tasks) {
                final filtered = tasks
                    .where((task) => _filter.matches(task))
                    .toList();
                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Row(
                        children: [
                          for (final filter in _DispatchFilter.values) ...[
                            ChoiceChip(
                              label: Text(
                                '${filter.label} '
                                '(${tasks.where(filter.matches).length})',
                              ),
                              selected: _filter == filter,
                              onSelected: (_) =>
                                  setState(() => _filter = filter),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: filtered.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 72),
                                  _EmptyState(isAdmin: isSupervisor),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  96,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final task = filtered[index];
                                  return _DispatchTile(
                                    task: task,
                                    cancelling:
                                        _cancellingId == task.dispatchId,
                                    onCancel: isSupervisor && task.isActive
                                        ? () => _cancelTask(task)
                                        : null,
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isSupervisor
          ? FloatingActionButton.extended(
              onPressed: _createDispatch,
              icon: const Icon(Icons.add_task),
              label: const Text('Buat tugas'),
            )
          : null,
      bottomNavigationBar: CleanBottomNav(
        active: CleanTab.dispatch,
        role: ranger?.role ?? 'ranger',
        onTap: _openTab,
      ),
    );
  }
}

class _DispatchTile extends StatelessWidget {
  const _DispatchTile({
    required this.task,
    this.onCancel,
    this.cancelling = false,
  });

  final DispatchTask task;
  final VoidCallback? onCancel;
  final bool cancelling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final statusColor = task.status.color(context);
    final statusSoft = task.status.softColor(context);
    final priorityColor = task.priority.color(context);
    final prioritySoft = task.priority.softColor(context);
    return Card(
      child: InkWell(
        onTap: () => context.push(AppRoutes.dispatchDetail(task.dispatchId)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: statusSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(task.status.icon, color: statusColor, size: 21),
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
                                task.hotspotId,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SoftBadge(
                              label: task.priority.label,
                              foreground: priorityColor,
                              background: prioritySoft,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          task.conservationArea ?? 'Di luar kawasan',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              task.status.icon,
                              size: 13,
                              color: statusColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              task.status.label,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (task.deadlineAt != null) ...[
                              Text(
                                ' · ',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: p.tertiary,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  task.isOverdue
                                      ? 'Lewat deadline'
                                      : 's/d ${AppFormatters.timeId(task.deadlineAt!)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: task.isOverdue
                                        ? p.critText
                                        : p.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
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
              if (onCancel != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: cancelling ? null : onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: p.critText,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: cancelling
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Batalkan'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Icon(Icons.assignment_outlined, size: 52, color: p.tertiary),
          const SizedBox(height: 12),
          Text(
            isAdmin ? 'Belum ada tugas dispatch' : 'Tidak ada tugas aktif',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            isAdmin
                ? 'Tugas dibuat otomatis dari hotspot kritis, atau lewat tombol '
                      '"Buat tugas" di kanan bawah.'
                : 'Tugas ground-check dari Pusdalops akan muncul di sini — '
                      'termasuk saat aplikasi menerima alert realtime.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }
}
