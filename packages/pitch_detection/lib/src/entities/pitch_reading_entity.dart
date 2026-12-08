// What one window of sound held: its loudness (RMS, 0 to 1), the pitch
// found in it, null when none was, and how clearly periodic it was (0 to 1:
// near 1 a steady tone, low for noise and transitions).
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
