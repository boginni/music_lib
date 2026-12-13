import 'package:flutter/painting.dart';
import 'package:music_assets/music_assets.dart';

import 'smufl_glyph_enum.dart';
import 'records/glyph_color_record.dart';
import 'records/laid_out_glyph_record.dart';

class GlyphPainter {
  GlyphPainter(this.sp);

  final double sp;

  final _laidOut = <GlyphColorRecord, LaidOutGlyphRecord>{};

  /// Playback fades colors every frame, so each frame brings new keys.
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

    final laidOut = _laidOut[GlyphColorRecord(glyph: glyph, color: color)] ??=
        _layOutGlyph(glyph, color);
    final tp = laidOut.text;
    final baseline = laidOut.baseline;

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

  void paintAccidental(
    Canvas canvas,
    String sign,
    double x,
    double y,
    Color color, {
    bool alignRight = false,
  }) {
    final glyph = switch (sign) {
      '#' => SmuflGlyphEnum.accidentalSharp,
      'b' => SmuflGlyphEnum.accidentalFlat,
      'n' => SmuflGlyphEnum.accidentalNatural,
      '##' => SmuflGlyphEnum.accidentalDoubleSharp,
      'bb' => SmuflGlyphEnum.accidentalDoubleFlat,
      _ => null,
    };

    if (glyph == null) {
      return;
    }

    final leftEdge = alignRight ? x - glyph.right * sp : x - glyph.left * sp;

    paint(canvas, glyph, Offset(leftEdge, y), color);
  }

  void clear() {
    for (final laidOut in _laidOut.values) {
      laidOut.text.dispose();
    }

    _laidOut.clear();
  }

  LaidOutGlyphRecord _layOutGlyph(SmuflGlyphEnum glyph, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(glyph.codepoint),
        style: TextStyle(
          fontFamily: bravuraFont,
          package: musicAssetsPackage,
          fontSize: 4 * sp,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    return LaidOutGlyphRecord(
      text: tp,
      baseline: tp.computeDistanceToActualBaseline(TextBaseline.alphabetic),
    );
  }
}
