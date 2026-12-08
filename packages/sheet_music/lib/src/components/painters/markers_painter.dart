import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../entities/score_marker_entity.dart';
import '../../entities/score_marker_kind_enum.dart';
import '../../layout/score_layout.dart';

// The markers on line `index`: a line through its staves, with a flag at
// the top pointing into the span it opens or closes.
class MarkersPainter extends CustomPainter {
  MarkersPainter({
    required this.layout,
    required this.index,
    required this.markers,
  });

  final ScoreLayout layout;
  final int index;
  final List<ScoreMarkerEntity> markers;

  @override
  void paint(Canvas canvas, Size size) {
    final system = layout.systems[index];
    final sp = layout.sp;
    final top = system.staffTops.first - sp * 2.5;
    final bottom = system.staffTops.last + sp * 5;
    for (final marker in markers) {
      final x = layout.markerX(index, marker);
      if (x == null) {
        continue;
      }
      final paint = Paint()..color = marker.color;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        paint..strokeWidth = math.max(2, sp * 0.25),
      );
      final into = marker.kind == ScoreMarkerKindEnum.start ? 1 : -1;
      canvas.drawPath(
        Path()
          ..moveTo(x, top)
          ..lineTo(x + into * sp * 1.6, top + sp * 0.8)
          ..lineTo(x, top + sp * 1.6)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(MarkersPainter old) =>
      old.layout != layout ||
      old.index != index ||
      !_same(old.markers, markers);

  static bool _same(List<ScoreMarkerEntity> a, List<ScoreMarkerEntity> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((s) => s);
}
