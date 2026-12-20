import 'package:flutter/material.dart';

import '../../../core/sync/sync_status.dart';
import '../../../core/theme/app_colors.dart';

/// Gaya visual status sinkronisasi yang konsisten di riwayat & detail.
extension SyncStatusStyle on SyncStatus {
  Color color(BuildContext context) => switch (this) {
        SyncStatus.draft => context.palette.warnText,
        SyncStatus.pending => context.palette.warnText,
        SyncStatus.syncing => context.palette.infoText,
        SyncStatus.synced => context.palette.okText,
        SyncStatus.failed => context.palette.critText,
      };

  Color softColor(BuildContext context) => switch (this) {
        SyncStatus.draft => context.palette.warnSoft,
        SyncStatus.pending => context.palette.warnSoft,
        SyncStatus.syncing => context.palette.infoSoft,
        SyncStatus.synced => context.palette.okSoft,
        SyncStatus.failed => context.palette.critSoft,
      };

  IconData get icon => switch (this) {
        SyncStatus.draft => Icons.edit_note,
        SyncStatus.pending => Icons.schedule,
        SyncStatus.syncing => Icons.cloud_sync_outlined,
        SyncStatus.synced => Icons.cloud_done_outlined,
        SyncStatus.failed => Icons.error_outline,
      };
}
