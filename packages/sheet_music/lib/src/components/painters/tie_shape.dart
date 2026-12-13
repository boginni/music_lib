import 'dart:ui';

import 'engraving.dart';

void paintTie(
  Canvas canvas, {
  required double x0,
  required double x1,
  required double y,
  required double bend,
  required double sp,
  required Color color,
}) {
  final end = engraving.tieEndpoint * sp;

  final inner = (engraving.tieMidpoint - engraving.tieEndpoint) * sp;

  final sign = bend.sign;

  const peakOfCubicHandles = 0.75;
  final outer = bend / peakOfCubicHandles;

  final under =
      (bend.abs() - inner).clamp(0, double.infinity) *
      sign /
      peakOfCubicHandles;

  final firstHandleX = x0 + (x1 - x0) / 4;
  final secondHandleX = x1 - (x1 - x0) / 4;
  final path = Path()
    ..moveTo(x0, y)
    ..cubicTo(firstHandleX, y + outer, secondHandleX, y + outer, x1, y)
    ..cubicTo(secondHandleX, y + under, firstHandleX, y + under, x0, y)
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
