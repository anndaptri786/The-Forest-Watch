import 'package:flutter/foundation.dart';

import '../../../core/sync/sync_status.dart';
import '../../reporting/domain/report_draft.dart';

/// Laporan yang tersimpan di perangkat (outbox + riwayat — F-07/F-08).
///
/// Data disimpan sebagai JSON map di box Hive [HiveBoxes.outbox] dengan
/// [clientId] sebagai key, sehingga aman dari duplikasi saat sinkronisasi
/// diulang (idempotensi backend memakai `client_id` yang sama).
@immutable
class StoredReport {
  const StoredReport({
    required this.clientId,
    required this.draft,
    required this.photoPaths,
    required this.createdAt,
    required this.updatedAt,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.nextAttemptAt,
    this.serverReportId,
    this.serverStatus,
    this.serverSyncedAt,
    this.serverDashboardBroadcast = false,
  });

  final String clientId;
  final ReportDraft draft;

  /// Path foto di direktori dokumen aplikasi (persisten, aman offline).
  final List<String> photoPaths;

  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus status;

  /// Jumlah percobaan pengiriman (termasuk yang gagal).
  final int attempts;
  final String? lastError;

  /// Waktu percobaan berikutnya (backoff) — null berarti siap dikirim.
  final DateTime? nextAttemptAt;

  final String? serverReportId;
  final String? serverStatus;
  final DateTime? serverSyncedAt;
  final bool serverDashboardBroadcast;

  bool get isSynced => status == SyncStatus.synced;

  bool get awaitingSync =>
      status == SyncStatus.pending || status == SyncStatus.syncing;

  /// True jika laporan sudah jatuh tempo untuk dicoba lagi.
  bool isDue(DateTime now) =>
      nextAttemptAt == null || !nextAttemptAt!.isAfter(now);

  StoredReport copyWith({
    SyncStatus? status,
    int? attempts,
    String? lastError,
    bool clearError = false,
    DateTime? nextAttemptAt,
    bool clearNextAttempt = false,
    String? serverReportId,
    String? serverStatus,
    DateTime? serverSyncedAt,
    bool? serverDashboardBroadcast,
    DateTime? updatedAt,
  }) {
    return StoredReport(
      clientId: clientId,
      draft: draft,
      photoPaths: photoPaths,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: clearError ? null : (lastError ?? this.lastError),
      nextAttemptAt:
          clearNextAttempt ? null : (nextAttemptAt ?? this.nextAttemptAt),
      serverReportId: serverReportId ?? this.serverReportId,
      serverStatus: serverStatus ?? this.serverStatus,
      serverSyncedAt: serverSyncedAt ?? this.serverSyncedAt,
      serverDashboardBroadcast:
          serverDashboardBroadcast ?? this.serverDashboardBroadcast,
    );
  }

  Map<String, dynamic> toJson() => {
        'client_id': clientId,
        'draft': draft.toJson(),
        'photo_paths': photoPaths,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'status': status.name,
        'attempts': attempts,
        'last_error': lastError,
        'next_attempt_at': nextAttemptAt?.toUtc().toIso8601String(),
        'server_report_id': serverReportId,
        'server_status': serverStatus,
        'server_synced_at': serverSyncedAt?.toUtc().toIso8601String(),
        'server_dashboard_broadcast': serverDashboardBroadcast,
      };

  factory StoredReport.fromJson(Map<String, dynamic> json) {
    final draftJson = Map<String, dynamic>.from(json['draft'] as Map);
    final paths = (json['photo_paths'] as List?)?.cast<String>() ?? const [];
    DateTime? parseDate(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;

    return StoredReport(
      clientId: json['client_id'] as String,
      draft: ReportDraft.fromJson(draftJson),
      photoPaths: paths,
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(json['updated_at']) ?? DateTime.now(),
      status: SyncStatus.values.asNameMap()[json['status']] ??
          SyncStatus.pending,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastError: json['last_error'] as String?,
      nextAttemptAt: parseDate(json['next_attempt_at']),
      serverReportId: json['server_report_id'] as String?,
      serverStatus: json['server_status'] as String?,
      serverSyncedAt: parseDate(json['server_synced_at']),
      serverDashboardBroadcast:
          json['server_dashboard_broadcast'] as bool? ?? false,
    );
  }
}
