import 'package:flutter/painting.dart';

import '../smufl_glyph_enum.dart';

final class GlyphColorRecord {
  const GlyphColorRecord({
    required this.glyph,
    required this.color,
  });

  final SmuflGlyphEnum glyph;
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is GlyphColorRecord && other.glyph == glyph && other.color == color;

  @override
  int get hashCode => Object.hash(glyph, color);
}
