/// Bravura's engravingDefaults, in staff spaces.
const engraving = EngravingSettings();

class EngravingSettings {
  const EngravingSettings({
    this.staffLine = 0.13,
    this.stem = 0.12,
    this.legerLine = 0.16,
    this.legerExtension = 0.4,
    this.thinBarline = 0.16,
    this.tieEndpoint = 0.1,
    this.tieMidpoint = 0.22,
    this.stemAttach = 0.168,
  });

  final double staffLine;
  final double stem;
  final double legerLine;
  final double legerExtension;
  final double thinBarline;
  final double tieEndpoint;
  final double tieMidpoint;
  final double stemAttach;
}
