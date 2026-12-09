class PitchFilterConfigEntity {
  const PitchFilterConfigEntity({
    this.gateDecibels = 0,
    this.gateWindows = 40,
    this.maxJumpCents = 0,
    this.jumpWindows = 2,
    this.median = 1,
  });

  final double gateDecibels;
  final int gateWindows;

  final double maxJumpCents;
  final int jumpWindows;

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
