import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/sync/sync_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../reporting/domain/report_draft.dart';
import '../domain/stored_report.dart';
import 'report_status_style.dart';
import 'reports_history_providers.dart';

/// Detail satu laporan lokal, termasuk status sinkronisasi dan foto bukti.
class ReportDetailPage extends ConsumerWidget {
  const ReportDetailPage({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsHistoryProvider);
    return Scaffold(
      body: Column(
        children: [
          const CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Detail Laporan',
          ),
          Expanded(
            child: reportsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => const Center(
                child: Text('Gagal memuat detail laporan.'),
              ),
              data: (reports) {
                StoredReport? report;
                for (final item in reports) {
                  if (item.clientId == clientId) {
                    report = item;
                    break;
                  }
                }
                if (report == null) {
                  return const Center(
                    child: Text('Laporan tidak ditemukan di perangkat ini.'),
                  );
                }
                return _ReportDetailBody(report: report);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportDetailBody extends ConsumerWidget {
  const _ReportDetailBody({required this.report});

  final StoredReport report;

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final engine = await ref.read(syncEngineProvider.future);
    StoredReport? stored;
    if (report.status == SyncStatus.failed) {
      stored = await engine.retry(report.clientId);
    } else {
      await engine.flush(force: true);
      final outbox = await ref.read(reportOutboxProvider.future);
      stored = outbox.get(report.clientId);
    }
    if (!context.mounted) return;
    final message = stored?.isSynced == true
        ? 'Laporan berhasil dikirim ke server.'
        : 'Laporan masih menunggu koneksi. Akan dikirim otomatis.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final draft = report.draft;
    final status = report.status;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        _StatusBanner(report: report),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Data Lapangan', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                _DetailRow(
                  label: 'Status urgensi',
                  value: draft.urgencyStatus.label,
                ),
                _DetailRow(label: 'Deskripsi', value: draft.description),
                _DetailRow(
                  label: 'Lokasi',
                  value: AppFormatters.coordinate(
                    draft.latitude,
                    draft.longitude,
                  ),
                ),
                if (draft.gpsAccuracyM != null)
                  _DetailRow(
                    label: 'Akurasi GPS',
                    value: '±${draft.gpsAccuracyM!.toStringAsFixed(0)} m',
                  ),
                _DetailRow(
                  label: 'Hotspot terkait',
                  value: draft.hotspotId ?? 'Tidak terhubung',
                ),
                _DetailRow(
                  label: 'Estimasi luas',
                  value: draft.estimatedAreaM2 == null
                      ? '-'
                      : '${draft.estimatedAreaM2!.toStringAsFixed(0)} m²',
                ),
                _DetailRow(
                  label: 'Vegetasi',
                  value: draft.vegetationType ?? '-',
                ),
                _DetailRow(
                  label: 'Arah angin',
                  value: draft.windDirection ?? '-',
                ),
                _DetailRow(
                  label: 'Akses air',
                  value: draft.waterAccess?.label ?? '-',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto Bukti (${report.photoPaths.length})',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (report.photoPaths.isEmpty)
                  Text(
                    'Tidak ada foto tersimpan.',
                    style: theme.textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final path in report.photoPaths)
                        _PhotoPreview(path: path),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sinkronisasi', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                _DetailRow(label: 'Status', value: status.label),
                _DetailRow(
                  label: 'Dibuat',
                  value: AppFormatters.dateTimeId(report.createdAt),
                ),
                _DetailRow(
                  label: 'ID klien',
                  value: report.clientId.length > 8
                      ? report.clientId.substring(0, 8).toUpperCase()
                      : report.clientId.toUpperCase(),
                ),
                _DetailRow(
                  label: 'Percobaan kirim',
                  value: '${report.attempts}x',
                ),
                if (report.nextAttemptAt != null &&
                    status == SyncStatus.pending)
                  _DetailRow(
                    label: 'Percobaan berikutnya',
                    value: AppFormatters.dateTimeId(report.nextAttemptAt!),
                  ),
                if (report.lastError != null)
                  _DetailRow(label: 'Error terakhir', value: report.lastError!),
                if (report.serverReportId != null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  _DetailRow(
                    label: 'ID laporan server',
                    value: report.serverReportId!,
                  ),
                  _DetailRow(
                    label: 'Status server',
                    value: report.serverStatus ?? '-',
                  ),
                  if (report.serverSyncedAt != null)
                    _DetailRow(
                      label: 'Tersinkron',
                      value: AppFormatters.dateTimeId(report.serverSyncedAt!),
                    ),
                  _DetailRow(
                    label: 'Tampil di dashboard',
                    value: report.serverDashboardBroadcast ? 'Ya' : 'Tidak',
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!report.isSynced) ...[
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _sync(context, ref),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(
              status == SyncStatus.failed
                  ? 'Kirim Ulang Laporan'
                  : 'Sinkronkan Sekarang',
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Data tersimpan lokal di perangkat ini.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: p.tertiary),
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.report});

  final StoredReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = report.status;
    final color = status.color(context);
    final subtitle = switch (status) {
      SyncStatus.synced => 'Laporan sudah diterima server.',
      SyncStatus.failed =>
        'Pengiriman gagal. Periksa koneksi lalu kirim ulang.',
      SyncStatus.syncing => 'Sedang mengirim laporan...',
      SyncStatus.pending =>
        'Laporan menunggu koneksi dan akan dikirim otomatis.',
      SyncStatus.draft => 'Laporan masih berupa draf.',
    };
    return Card(
      color: status.softColor(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(status.icon, color: color, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.secondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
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

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(12),
          backgroundColor: Colors.black,
          child: InteractiveViewer(
            child: Image.file(
              File(path),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined, color: Colors.white),
            ),
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: 96,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: 96,
            height: 96,
            color: p.surfaceAlt,
            child: Icon(
              Icons.broken_image_outlined,
              color: p.tertiary,
            ),
          ),
        ),
      ),
    );
  }
}
