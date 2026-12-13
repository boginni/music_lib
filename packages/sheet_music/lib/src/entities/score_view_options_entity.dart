import 'package:flutter/foundation.dart';

class ScoreViewOptionsEntity {
  const ScoreViewOptionsEntity({
    this.hiddenParts = const {},
    this.hiddenStaves = const {},
    this.noteNames,
    this.fingering = true,
    this.staffSpace = 8,
    this.horizontal = false,
    this.follow = true,
    this.trailingBars = 0,
    this.fillWithBlankBars = false,
  });

  final Set<String> hiddenParts;

  final Set<int> hiddenStaves;

  final List<String>? noteNames;

  final bool fingering;

  final double staffSpace;

  final bool horizontal;

  final bool follow;

  final int trailingBars;

  final bool fillWithBlankBars;

  bool engravesDifferently(ScoreViewOptionsEntity otherOptions) =>
      !setEquals(otherOptions.hiddenStaves, hiddenStaves) ||
      otherOptions.staffSpace != staffSpace ||
      otherOptions.horizontal != horizontal ||
      otherOptions.fingering != fingering ||
      otherOptions.trailingBars != trailingBars ||
      otherOptions.fillWithBlankBars != fillWithBlankBars ||
      !listEquals(otherOptions.noteNames, noteNames);

  ScoreViewOptionsEntity copyWith({
    Set<String>? hiddenParts,
    Set<int>? hiddenStaves,
    List<String>? Function()? noteNames,
    bool? fingering,
    double? staffSpace,
    bool? horizontal,
    bool? follow,
    int? trailingBars,
    bool? fillWithBlankBars,
  }) {
    return ScoreViewOptionsEntity(
      hiddenParts: hiddenParts ?? this.hiddenParts,
      hiddenStaves: hiddenStaves ?? this.hiddenStaves,
      noteNames: noteNames == null ? this.noteNames : noteNames(),
      fingering: fingering ?? this.fingering,
      staffSpace: staffSpace ?? this.staffSpace,
      horizontal: horizontal ?? this.horizontal,
      follow: follow ?? this.follow,
      trailingBars: trailingBars ?? this.trailingBars,
      fillWithBlankBars: fillWithBlankBars ?? this.fillWithBlankBars,
    );
  }
}
