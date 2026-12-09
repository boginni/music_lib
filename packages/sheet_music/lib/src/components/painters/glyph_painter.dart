import 'package:flutter/painting.dart';
import 'package:music_assets/music_assets.dart';

import 'smufl_glyph_enum.dart';

class GlyphPainter {
  GlyphPainter(this.sp);

  final double sp;

  final _laidOut = <(SmuflGlyphEnum, Color), (TextPainter, double)>{};

  // Playback fades colors every frame, so each frame brings new keys.
  static const _limit = 256;

  void paint(
    Canvas canvas,
    SmuflGlyphEnum glyph,
    Offset origin,
    Color color, {
    double scale = 1,
  }) {
    if (_laidOut.length > _limit) {
      clear();
    }
    final (tp, baseline) = _laidOut[(glyph, color)] ??= _layout(glyph, color);
    if (scale == 1) {
      tp.paint(canvas, origin.translate(0, -baseline));
      return;
    }
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(scale);
    tp.paint(canvas, Offset(0, -baseline));
    canvas.restore();
  }

  void paintCentered(
    Canvas canvas,
    SmuflGlyphEnum glyph,
    Offset center,
    Color color,
  ) => paint(
    canvas,
    glyph,
    center.translate(-(glyph.left + glyph.width / 2) * sp, 0),
    color,
  );

  void clear() {
    for (final (tp, _) in _laidOut.values) {
      tp.dispose();
    }
    _laidOut.clear();
  }

  (TextPainter, double) _layout(SmuflGlyphEnum glyph, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(glyph.codepoint),
        style: TextStyle(
          fontFamily: MusicFonts.bravura,
          package: MusicFonts.package,
          fontSize: 4 * sp,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return (tp, tp.computeDistanceToActualBaseline(TextBaseline.alphabetic));
  }
}
