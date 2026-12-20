import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/sensor_device.dart';

/// Warna & ikon status sensor IoT.
extension SensorStatusUi on SensorStatus {
  Color color(BuildContext context) => switch (this) {
        SensorStatus.online => context.palette.okText,
        SensorStatus.alert => context.palette.critText,
        SensorStatus.offline => context.palette.tertiary,
      };

  Color softColor(BuildContext context) => switch (this) {
        SensorStatus.online => context.palette.okSoft,
        SensorStatus.alert => context.palette.critSoft,
        SensorStatus.offline => context.palette.surfaceAlt,
      };

  IconData get icon => switch (this) {
        SensorStatus.online => Icons.sensors,
        SensorStatus.alert => Icons.local_fire_department,
        SensorStatus.offline => Icons.sensors_off,
      };
}
