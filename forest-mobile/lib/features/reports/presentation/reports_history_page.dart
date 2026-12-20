import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/sync/sync_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../reporting/domain/report_draft.dart';
import '../domain/stored_report.dart';
import 'report_status_style.dart';
import 'reports_history_providers.dart';

/// Filter status pada riwayat laporan.
enum _ReportFilter {
  all('Semua'),
  pending('Menunggu'),
  synced('Terkirim'),
  failed('Gagal');

  const _ReportFilter(this.label);

  final String label;

  bool matches(StoredReport report) => switch (this) {
        _ReportFilter.all => true,
        _ReportFilter.pending => report.awaitingSync,
        _ReportFilter.synced => report.status == SyncStatus.synced,
        _ReportFilter.failed => report.status == SyncStatus.failed,
      };
}

/// Riwayat laporan ranger + status sinkronisasi (F-08).
class ReportsHistoryPage extends ConsumerStatefulWidget {
  const ReportsHistoryPage({super.key});

  @override
  ConsumerState<ReportsHistoryPage> createState() => _ReportsHistoryPageState();
}

class _ReportsHistoryPageState extends ConsumerState<ReportsHistoryPage> {
  _ReportFilter _filter = _ReportFilter.all;

  Future<void> _syncNow() async {
    final engine = await ref.read(syncEngineProvider.future);
    await engine.flush(force: true);
    if (!mounted) return;
    final outbox = await ref.read(reportOutboxProvider.future);
    final pending = (await outbox.all())
        .where((report) => report.awaitingSync)
        .length;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pending == 0
              ? 'Semua laporan sudah tersinkron.'
              : '$pending laporan masih menunggu koneksi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsHistoryProvider);
    final p = context.palette;
    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Riwayat Laporan',
            trailing: [
              IconButton(
                onPressed: _syncNow,
                tooltip: 'Sinkronkan sekarang',
                icon: const Icon(Icons.sync, size: 22),
                color: p.heroText,
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 36, height: 36),
              ),
            ],
          ),
          Expanded(
            child: reportsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => const _HistoryMessage(
                icon: Icons.cloud_off_outlined,
                title: 'Gagal memuat riwayat laporan',
                message: 'Coba buka kembali halaman ini.',
              ),
              data: (reports) {
                final filtered =
                    reports.where((report) => _filter.matches(report)).toList();
                return Column(
                  children: [
                    _FilterBar(
                      reports: reports,
                      selected: _filter,
                      onSelected: (filter) =>
                          setState(() => _filter = filter),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _syncNow,
                        child: filtered.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 72),
                                  _HistoryMessage(
                                    icon: reports.isEmpty
                                        ? Icons.assignment_outlined
                                        : Icons.filter_alt_off_outlined,
                                    title: reports.isEmpty
                                        ? 'Belum ada laporan'
                                        : 'Tidak ada laporan dengan status ini',
                                    message: reports.isEmpty
                                        ? 'Laporan yang Anda buat akan muncul di '
                                            'sini — termasuk laporan yang dibuat '
                                            'saat offline.'
                                        : 'Ubah filter untuk melihat laporan '
                                            'lainnya.',
                                  ),
                                ],
                              )
                            : ListView.separated(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 24),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) => _ReportTile(
                                  report: filtered[index],
                                ),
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
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.reports,
    required this.selected,
    required this.onSelected,
  });

  final List<StoredReport> reports;
  final _ReportFilter selected;
  final ValueChanged<_ReportFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          for (final filter in _ReportFilter.values) ...[
            ChoiceChip(
              label: Text(
                '${filter.label} '
                '(${reports.where(filter.matches).length})',
              ),
              selected: selected == filter,
              onSelected: (_) => onSelected(filter),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});

  final StoredReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = report.status;
    final color = status.color(context);
    final soft = status.softColor(context);
    final shortId = report.clientId.length > 8
        ? report.clientId.substring(0, 8).toUpperCase()
        : report.clientId.toUpperCase();
    return Card(
      child: InkWell(
        onTap: () => context.push(AppRoutes.reportDetail(report.clientId)),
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
                child: Icon(status.icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.draft.urgencyStatus.label,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      report.draft.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${AppFormatters.dateTimeId(report.createdAt)} · $shortId',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.palette.tertiary,
                      ),
                    ),
                    if (report.lastError != null && !report.isSynced) ...[
                      const SizedBox(height: 4),
                      Text(
                        report.lastError!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: context.palette.critText),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: status),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    return SoftBadge(
      label: status.label,
      foreground: status.color(context),
      background: status.softColor(context),
      icon: status.icon,
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Icon(icon, size: 52, color: p.tertiary),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
