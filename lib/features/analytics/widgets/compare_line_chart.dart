import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Two lines across weeks 1 to 6: a dashed target and a solid actual.
class CompareLineChart extends StatelessWidget {
  const CompareLineChart({
    super.key,
    required this.target,
    required this.actual,
    required this.format,
    this.zeroBased = true,
    this.height = 200,
  });

  final List<double?> target;
  final List<double?> actual;
  final String Function(double) format;

  /// True: the bottom of the chart is 0. False: it starts near the lowest value.
  final bool zeroBased;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10) ??
        const TextStyle(fontSize: 10);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ComparePainter(
          target: target,
          actual: actual,
          format: format,
          zeroBased: zeroBased,
          labelStyle: style,
        ),
      ),
    );
  }
}

class _ComparePainter extends CustomPainter {
  _ComparePainter({
    required this.target,
    required this.actual,
    required this.format,
    required this.zeroBased,
    required this.labelStyle,
  });

  final List<double?> target;
  final List<double?> actual;
  final String Function(double) format;
  final bool zeroBased;
  final TextStyle labelStyle;

  static const double _left = 46;
  static const double _right = 10;
  static const double _top = 10;
  static const double _bottom = 24;
  static const double _inset = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final weeks = math.max(target.length, actual.length);
    final values = [...target, ...actual].whereType<double>().toList();
    if (weeks == 0 || values.isEmpty) return;

    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    if (zeroBased) {
      minY = 0;
    } else {
      final pad = math.max((maxY - minY) * 0.2, 0.05);
      minY = math.max(0.0, minY - pad);
      maxY = maxY + pad;
    }
    maxY = maxY + (maxY - minY) * 0.08;
    if (maxY <= minY) maxY = minY + 1;

    final chart = Rect.fromLTWH(
      _left,
      _top,
      size.width - _left - _right,
      size.height - _top - _bottom,
    );

    double xAt(int i) => weeks == 1
        ? chart.center.dx
        : chart.left + _inset + (chart.width - 2 * _inset) * i / (weeks - 1);
    double yAt(double v) =>
        chart.bottom - chart.height * (v - minY) / (maxY - minY);

    // Grid lines and the numbers on the left
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var k = 0; k <= 4; k++) {
      final v = minY + (maxY - minY) * k / 4;
      final y = yAt(v);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
      _text(canvas, format(v), Offset(chart.left - 6, y), TextAlign.right);
    }

    // Week labels along the bottom
    for (var i = 0; i < weeks; i++) {
      _text(canvas, 'W${i + 1}', Offset(xAt(i), chart.bottom + 12),
          TextAlign.center);
    }

    _series(canvas, target, xAt, yAt,
        color: AppColors.mutedText, dashed: true);
    _series(canvas, actual, xAt, yAt, color: AppColors.primary, dashed: false);
  }

  void _series(
    Canvas canvas,
    List<double?> values,
    double Function(int) xAt,
    double Function(double) yAt, {
    required Color color,
    required bool dashed,
  }) {
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        if (values[i] != null) Offset(xAt(i), yAt(values[i]!)),
    ];
    if (points.isEmpty) return;

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      final line = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = dashed ? 2 : 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(dashed ? _dash(path) : path, line);
    }

    for (final p in points) {
      if (dashed) {
        canvas.drawCircle(p, 3.5, Paint()..color = color);
      } else {
        canvas.drawCircle(p, 5.5, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          5.5,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
    }
  }

  /// Turns a solid path into a dashed one.
  Path _dash(Path source) {
    const dash = 7.0;
    const gap = 5.0;
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        out.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += dash + gap;
      }
    }
    return out;
  }

  void _text(Canvas canvas, String value, Offset anchor, TextAlign align) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: labelStyle),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: _left);

    final dx = switch (align) {
      TextAlign.right => anchor.dx - painter.width,
      TextAlign.left => anchor.dx,
      _ => anchor.dx - painter.width / 2,
    };
    painter.paint(canvas, Offset(dx, anchor.dy - painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ComparePainter oldDelegate) => true;
}