import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/dispatch_task.dart';

/// Warna & ikon status dispatch untuk UI.
extension DispatchStatusUi on DispatchStatus {
  Color color(BuildContext context) => switch (this) {
        DispatchStatus.pending => context.palette.warnText,
        DispatchStatus.accepted => context.palette.infoText,
        DispatchStatus.enRoute => context.palette.infoText,
        DispatchStatus.completed => context.palette.okText,
        DispatchStatus.declined => context.palette.critText,
        DispatchStatus.cancelled => context.palette.tertiary,
      };

  Color softColor(BuildContext context) => switch (this) {
        DispatchStatus.pending => context.palette.warnSoft,
        DispatchStatus.accepted => context.palette.infoSoft,
        DispatchStatus.enRoute => context.palette.infoSoft,
        DispatchStatus.completed => context.palette.okSoft,
        DispatchStatus.declined => context.palette.critSoft,
        DispatchStatus.cancelled => context.palette.surfaceAlt,
      };

  IconData get icon => switch (this) {
        DispatchStatus.pending => Icons.inbox_outlined,
        DispatchStatus.accepted => Icons.assignment_turned_in_outlined,
        DispatchStatus.enRoute => Icons.directions_walk,
        DispatchStatus.completed => Icons.check_circle_outline,
        DispatchStatus.declined => Icons.cancel_outlined,
        DispatchStatus.cancelled => Icons.block_outlined,
      };
}
