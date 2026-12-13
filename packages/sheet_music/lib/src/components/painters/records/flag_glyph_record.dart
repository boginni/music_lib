import '../smufl_glyph_enum.dart';

final class FlagGlyphRecord {
  const FlagGlyphRecord({
    required this.glyph,
    required this.anchor,
  });

  final SmuflGlyphEnum glyph;
  final double anchor;
}
