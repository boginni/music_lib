class PitchReadingEntity {
  const PitchReadingEntity({
    required this.rms,
    this.frequency,
    this.clarity = 0,
  });

  final double rms;
  final double? frequency;
  final double clarity;
}
