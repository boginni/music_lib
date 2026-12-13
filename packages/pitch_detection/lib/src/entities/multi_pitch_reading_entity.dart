import 'records/pitch_strength_record.dart';

/// The notes found sounding together in one window: each pitch with its
/// strength (1 for the strongest), strongest first, and the window's
/// loudness (RMS, 0 to 1).
class MultiPitchReadingEntity {
  const MultiPitchReadingEntity({required this.rms, this.pitches = const []});

  final double rms;
  final List<PitchStrengthRecord> pitches;
}
