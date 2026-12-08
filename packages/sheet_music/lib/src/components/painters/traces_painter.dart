import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../controllers/score_trace_store.dart';
import '../../entities/score_colors.dart';
import '../../layout/score_layout.dart';

// The strokes of `traces` on line `index`, repainted as they grow.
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

  // A Catmull-Rom curve through every point: each stretch leaves a point
  // heading from the one before it towards the one after, so the stroke
  // flows through a spike instead of turning a corner at it.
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
