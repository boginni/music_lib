enum SmuflGlyphEnum {
  gClef(0xE050, 0.0, -2.632, 2.684, 4.392),
  fClef(0xE062, -0.02, -2.54, 2.736, 1.048),
  cClef(0xE05C, 0.0, -2.024, 2.796, 2.024),
  clef8(0xE07D, 0.0, 0.0, 0.82, 0.988),
  noteheadBlack(0xE0A4, 0.0, -0.5, 1.18, 0.5),
  noteheadHalf(0xE0A3, 0.0, -0.5, 1.18, 0.5),
  noteheadWhole(0xE0A2, 0.0, -0.5, 1.688, 0.5),
  noteheadXBlack(0xE0A9, 0.0, -0.5, 1.16, 0.5),
  flag8thUp(0xE240, 0.0, -3.24, 1.056, 0.036),
  flag8thDown(0xE241, 0.0, -0.056, 1.224, 3.232),
  flag16thUp(0xE242, 0.0, -3.252, 1.116, 0.008),
  flag16thDown(0xE243, 0.0, -0.036, 1.164, 3.248026),
  flag32ndUp(0xE244, 0.0, -3.248, 1.044, 0.596),
  flag32ndDown(0xE245, 0.0, -0.688, 1.092, 3.248),
  restWhole(0xE4E3, 0.0, -0.54, 1.128, 0.036),
  restHalf(0xE4E4, 0.0, -0.008, 1.128, 0.568),
  restQuarter(0xE4E5, 0.004, -1.5, 1.08, 1.492),
  rest8th(0xE4E6, 0.0, -1.004, 0.988, 0.696),
  rest16th(0xE4E7, 0.0, -2.0, 1.28, 0.716),
  rest32nd(0xE4E8, 0.0, -2.0, 1.452, 1.704),
  accidentalSharp(0xE262, 0.0, -1.392, 0.996, 1.4),
  accidentalFlat(0xE260, 0.0, -0.7, 0.904, 1.756),
  accidentalNatural(0xE261, 0.0, -1.34, 0.672, 1.364),
  accidentalDoubleSharp(0xE263, 0.0, -0.5, 0.988, 0.508),
  accidentalDoubleFlat(0xE264, 0.0, -0.7, 1.644, 1.748),
  brace(0xE000, 0.0, -0.002531, 0.277415, 4.00244),
  timeSig0(0xE080, 0.08, -1.0, 1.8, 1.004),
  timeSig1(0xE081, 0.08, -1.0, 1.256, 1.004),
  timeSig2(0xE082, 0.08, -1.028, 1.704, 1.016),
  timeSig3(0xE083, 0.08, -1.004, 1.604, 0.996),
  timeSig4(0xE084, 0.08, -1.0, 1.8, 1.004),
  timeSig5(0xE085, 0.08, -1.004, 1.532, 0.984),
  timeSig6(0xE086, 0.08, -0.996, 1.656, 1.004),
  timeSig7(0xE087, 0.08, -1.0, 1.684, 0.996),
  timeSig8(0xE088, 0.08, -1.036, 1.664, 1.036),
  timeSig9(0xE089, 0.08, -0.996, 1.656, 1.004);

  const SmuflGlyphEnum(
    this.codepoint,
    this.left,
    this.bottom,
    this.right,
    this.top,
  );

  final int codepoint;
  final double left;
  final double bottom;
  final double right;
  final double top;

  double get width => right - left;

  static SmuflGlyphEnum timeSig(int digit) => values[timeSig0.index + digit];
}
