import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Grafik garis ringan tanpa dependency tambahan (Fase 3 — sensor IoT).
class MetricLineChart extends StatelessWidget {
  const MetricLineChart({
    super.key,
    required this.values,
    required this.color,
    this.threshold,
    this.height = 108,
  });

  final List<double> values;
  final Color color;
  final double? threshold;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _MetricPainter(
          values: values,
          color: color,
          threshold: threshold,
          gridColor: p.sep,
          thresholdColor: p.critFill,
        ),
      ),
    );
  }
}

class _MetricPainter extends CustomPainter {
  _MetricPainter({
    required this.values,
    required this.color,
    required this.threshold,
    required this.gridColor,
    required this.thresholdColor,
  });

  final List<double> values;
  final Color color;
  final double? threshold;
  final Color gridColor;
  final Color thresholdColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    var min = values.reduce(math.min);
    var max = values.reduce(math.max);
    if (threshold != null) {
      min = math.min(min, threshold!);
      max = math.max(max, threshold!);
    }
    if ((max - min).abs() < 0.5) {
      max = min + 1;
    }
    final range = max - min;
    final padding = range * 0.12;
    min -= padding;
    max += padding;

    double xFor(int index) => values.length == 1
        ? size.width / 2
        : size.width * index / (values.length - 1);
    double yFor(double value) =>
        size.height - ((value - min) / (max - min)) * size.height;

    if (threshold != null) {
      final thresholdPaint = Paint()
        ..color = thresholdColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.2;
      final y = yFor(threshold!);
      const dash = 5.0;
      var x = 0.0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + dash, size.width), y),
          thresholdPaint,
        );
        x += dash * 2;
      }
    }

    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final point = Offset(xFor(index), yFor(values[index]));
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, 0),
          Offset(0, size.height),
          [color.withValues(alpha: 0.24), color.withValues(alpha: 0.02)],
        ),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotPaint = Paint()..color = color;
    for (var index = 0; index < values.length; index++) {
      canvas.drawCircle(Offset(xFor(index), yFor(values[index])), 2.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MetricPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.threshold != threshold ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.thresholdColor != thresholdColor;
}
