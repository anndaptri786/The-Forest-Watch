import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/hotspot.dart';

/// Label & warna UI untuk tingkat risiko hotspot.
extension RiskLevelUi on RiskLevel {
  String get label => switch (this) {
        RiskLevel.critical => 'Kritis',
        RiskLevel.warning => 'Waspada',
        RiskLevel.low => 'Pantau',
      };

  Color color(BuildContext context) => switch (this) {
        RiskLevel.critical => context.palette.critText,
        RiskLevel.warning => context.palette.warnText,
        RiskLevel.low => context.palette.okText,
      };

  Color softColor(BuildContext context) => switch (this) {
        RiskLevel.critical => context.palette.critSoft,
        RiskLevel.warning => context.palette.warnSoft,
        RiskLevel.low => context.palette.okSoft,
      };

  Color fillColor(BuildContext context) => switch (this) {
        RiskLevel.critical => context.palette.critFill,
        RiskLevel.warning => context.palette.warnFill,
        RiskLevel.low => context.palette.okFill,
      };
}

/// Label aksi yang disarankan backend (bahasa Indonesia).
String actionLabel(String action) => switch (action) {
      'IMMEDIATE_GROUND_CHECK' => 'Ground-check segera',
      'SCHEDULE_GROUND_CHECK_2H' => 'Ground-check dalam 2 jam',
      'LOG_ONLY' => 'Catat & pantau',
      _ => action,
    };
