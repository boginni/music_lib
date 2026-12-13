final class PitchStrengthRecord {
  const PitchStrengthRecord({
    required this.frequency,
    required this.strength,
  });

  final double frequency;
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is PitchStrengthRecord &&
      other.frequency == frequency &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(frequency, strength);
}
