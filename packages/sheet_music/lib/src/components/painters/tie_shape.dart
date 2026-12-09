import 'dart:ui';

import 'engraving.dart';

abstract final class TieShape {
  static void paint(
    Canvas canvas, {
    required double x0,
    required double x1,
    required double y,
    required double bend,
    required double sp,
    required Color color,
  }) {
    final end = Engraving.tieEndpoint * sp;
    final inner = (Engraving.tieMidpoint - Engraving.tieEndpoint) * sp;
    final sign = bend.sign;
    // A cubic with both handles at h peaks at 3h/4.
    final outer = bend / 0.75;
    final under = (bend.abs() - inner).clamp(0, double.infinity) * sign / 0.75;
    final a = x0 + (x1 - x0) / 4;
    final b = x1 - (x1 - x0) / 4;
    final path = Path()
      ..moveTo(x0, y)
      ..cubicTo(a, y + outer, b, y + outer, x1, y)
      ..cubicTo(b, y + under, a, y + under, x0, y)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = end
          ..strokeJoin = StrokeJoin.round,
      );
  }
}
