import 'pitch_method_enum.dart';

class PitchDetectionConfigEntity {
  const PitchDetectionConfigEntity({
    this.minFrequency = 100,
    this.maxFrequency = 3500,
    this.silenceRmsThreshold = 0.02,
    this.method = PitchMethodEnum.autocorrelation,
    this.minClarity = 0,
    this.peakThreshold = 0.9,
  });

  final double minFrequency;

  final double maxFrequency;

  final double silenceRmsThreshold;

  final PitchMethodEnum method;

  // A window less clearly periodic than this has no pitch (0 keeps all).
  final double minClarity;

  // McLeod: the first peak at least this share of the highest is the note.
  final double peakThreshold;

  PitchDetectionConfigEntity copyWith({
    double? minFrequency,
    double? maxFrequency,
    double? silenceRmsThreshold,
    PitchMethodEnum? method,
    double? minClarity,
    double? peakThreshold,
  }) => PitchDetectionConfigEntity(
    minFrequency: minFrequency ?? this.minFrequency,
    maxFrequency: maxFrequency ?? this.maxFrequency,
    silenceRmsThreshold: silenceRmsThreshold ?? this.silenceRmsThreshold,
    method: method ?? this.method,
    minClarity: minClarity ?? this.minClarity,
    peakThreshold: peakThreshold ?? this.peakThreshold,
  );
}
