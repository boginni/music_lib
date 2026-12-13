import 'package:flutter/painting.dart';

final class LaidOutGlyphRecord {
  const LaidOutGlyphRecord({
    required this.text,
    required this.baseline,
  });

  final TextPainter text;
  final double baseline;
}
