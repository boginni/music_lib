// How PitchReadingFilter cleans the readings of a stream of windows. Each
// rule is off at its default.
class PitchFilterConfigEntity {
  const PitchFilterConfigEntity({
    this.gateDecibels = 0,
    this.gateWindows = 40,
    this.maxJumpCents = 0,
    this.jumpWindows = 2,
    this.median = 1,
  });

  // A window this many dB quieter than the loudest of the last
  // `gateWindows` has no pitch: a note's tail, the room ringing (0 is off).
  final double gateDecibels;
  final int gateWindows;

  // A pitch further than this from the last one taken is a slip (a
  // harmonic, a scrape) until `jumpWindows` in a row agree on it (0 is off).
  final double maxJumpCents;
  final int jumpWindows;

  // The pitch is the median of the last this many taken (1 is off): one wild
  // window vanishes, a slide survives, at half as many windows' lag.
  final int median;

  PitchFilterConfigEntity copyWith({
    double? gateDecibels,
    int? gateWindows,
    double? maxJumpCents,
    int? jumpWindows,
    int? median,
  }) => PitchFilterConfigEntity(
    gateDecibels: gateDecibels ?? this.gateDecibels,
    gateWindows: gateWindows ?? this.gateWindows,
    maxJumpCents: maxJumpCents ?? this.maxJumpCents,
    jumpWindows: jumpWindows ?? this.jumpWindows,
    median: median ?? this.median,
  );
}
