import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../controllers/score_trace_store.dart';
import '../../entities/score_colors.dart';
import '../../layout/score_layout.dart';

class TracesPainter extends CustomPainter {
  TracesPainter({
    required this.layout,
    required this.index,
    required this.traces,
    required this.colors,
  }) : super(repaint: traces);

  final ScoreLayout layout;
  final int index;
  final ScoreTraceStore traces;
  final ScoreColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final width = math.max(2.0, layout.sp * 0.3);
    for (final trace in traces.traces) {
      final paint = Paint()
        ..color =
            trace.color ??
            (trace.part == null ? colors.sounding : colors.part(trace.part!))
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      for (final points in layout.tracePaths(index, trace)) {
        if (trace.dots) {
          // Soft dots: solid in the middle, fading out at the rim.
          canvas.drawPoints(
            ui.PointMode.points,
            points,
            Paint()
              ..color = paint.color
              ..strokeWidth = width * 1.6
              ..strokeCap = StrokeCap.round
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.35),
          );
          continue;
        }
        if (points.length == 1) {
          canvas.drawCircle(
            points.single,
            width / 2,
            paint..style = PaintingStyle.fill,
          );
          continue;
        }
        canvas.drawPath(
          trace.smooth ? _smooth(points) : (Path()..addPolygon(points, false)),
          paint,
        );
      }
    }
  }

  static Path _smooth(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? 0 : i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 < points.length ? i + 2 : i + 1];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(TracesPainter old) =>
      old.layout != layout ||
      old.index != index ||
      old.traces != traces ||
      old.colors != colors;
}
