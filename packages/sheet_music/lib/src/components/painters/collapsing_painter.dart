import 'package:flutter/material.dart';

import '../../entities/collapse_entity.dart';

class CollapsingPainter extends CustomPainter {
  CollapsingPainter(
    this.inner,
    this.collapse,
    this.paper, {
    this.fadeBands = true,
    super.repaint,
  });

  final CustomPainter inner;
  final CollapseEntity? collapse;
  final Color paper;

  final bool fadeBands;

  @override
  void paint(Canvas canvas, Size size) {
    final entity = collapse;

    if (entity == null) {
      return inner.paint(canvas, size);
    }

    if (entity.shrink == 0 && fadeBands) {
      inner.paint(canvas, size);

      final cover = Paint()..color = paper.withValues(alpha: entity.fade);

      for (final band in entity.bands) {
        canvas.drawRect(
          Rect.fromLTRB(0, band.top, size.width, band.bottom),
          cover,
        );
      }

      return;
    }

    void piece(double pieceTop, double pieceBottom, double up) {
      canvas
        ..save()
        ..translate(0, -up)
        ..clipRect(Rect.fromLTRB(0, pieceTop, size.width, pieceBottom));

      inner.paint(canvas, size);
      canvas.restore();
    }

    var shownFrom = 0.0;
    var up = 0.0;

    for (final band in entity.bands) {
      piece(shownFrom, band.top, up);
      up += (band.bottom - band.top) * entity.shrink;
      shownFrom = band.bottom;
    }

    piece(shownFrom, size.height + up, up);
  }

  @override
  bool shouldRepaint(CollapsingPainter old) =>
      old.collapse != collapse ||
      old.paper != paper ||
      inner.shouldRepaint(old.inner);
}
