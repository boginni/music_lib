/// How MultiPitchDetector finds the notes sounding together in a window.
class MultiPitchConfigEntity {
  const MultiPitchConfigEntity({
    this.minFrequency = 60,
    this.maxFrequency = 2100,
    this.silenceRmsThreshold = 0.02,
    this.maxNotes = 4,
    this.minStrength = 0.45,
    this.harmonics = 10,
    this.minFundamental = 0.2,
  });

  /// The lowest and highest fundamentals looked for.
  final double minFrequency;
  final double maxFrequency;

  final double silenceRmsThreshold;

  /// At most this many notes in a window.
  final int maxNotes;

  /// 0 to 1: a note weaker than this share of the strongest isn't taken.
  final double minStrength;

  /// How many partials of each note are weighed.
  final int harmonics;

  /// 0 to 1: a note whose fundamental is weaker than this share of its
  /// strongest partial isn't taken (a note below a chord, made up of the
  /// chord's partials). A violin's fundamental, weak as it is, passes.
  final double minFundamental;

  MultiPitchConfigEntity copyWith({
    double? minFrequency,
    double? maxFrequency,
    double? silenceRmsThreshold,
    int? maxNotes,
    double? minStrength,
    int? harmonics,
    double? minFundamental,
  }) => MultiPitchConfigEntity(
    minFrequency: minFrequency ?? this.minFrequency,
    maxFrequency: maxFrequency ?? this.maxFrequency,
    silenceRmsThreshold: silenceRmsThreshold ?? this.silenceRmsThreshold,
    maxNotes: maxNotes ?? this.maxNotes,
    minStrength: minStrength ?? this.minStrength,
    harmonics: harmonics ?? this.harmonics,
    minFundamental: minFundamental ?? this.minFundamental,
  );
}
