import 'dart:math' as math;

const spacing = SpacingSettings();

class SpacingSettings {
  const SpacingSettings({
    this.labelWidth = 6.0,
    this.clef = 3.6,
    this.keyAccidental = 1.0,
    this.timeSignature = 2.6,
    this.barPadStart = 1.4,
    this.barPadEnd = 0.8,
    this.accidental = 1.2,
    this.staffGap = 1.5,
    this.systemGap = 3.0,
    this.minAbove = 3.0,
    this.minBelow = 2.5,
    this.stem = 3.5,
    this.headWidth = 1.3,
  });

  final double labelWidth;
  final double clef;
  final double keyAccidental;
  final double timeSignature;
  final double barPadStart;
  final double barPadEnd;
  final double accidental;
  final double staffGap;
  final double systemGap;
  final double minAbove;
  final double minBelow;
  final double stem;
  final double headWidth;

  double after(double quarters) => 1.5 + 2.2 * math.sqrt(quarters);
}
