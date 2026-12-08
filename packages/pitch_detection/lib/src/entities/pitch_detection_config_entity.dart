class PitchDetectionConfigEntity {
  const PitchDetectionConfigEntity({
    this.minFrequency = 100,
    this.maxFrequency = 3500,
    this.silenceRmsThreshold = 0.02,
  });

  final double minFrequency;

  final double maxFrequency;

  final double silenceRmsThreshold;

  PitchDetectionConfigEntity copyWith({
    double? minFrequency,
    double? maxFrequency,
    double? silenceRmsThreshold,
  }) => PitchDetectionConfigEntity(
    minFrequency: minFrequency ?? this.minFrequency,
    maxFrequency: maxFrequency ?? this.maxFrequency,
    silenceRmsThreshold: silenceRmsThreshold ?? this.silenceRmsThreshold,
  );
}
