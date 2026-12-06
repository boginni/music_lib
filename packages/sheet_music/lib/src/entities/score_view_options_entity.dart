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
  });

  final Set<String> hiddenParts;

  // Indices into the score's staves left out, whatever their part (one staff
  // of a grand staff, say).
  final Set<int> hiddenStaves;

  // Seven names, C to B, written under the notes; null writes none.
  final List<String>? noteNames;

  // Whether the notes' fingering is drawn.
  final bool fingering;

  // Pixels between two staff lines: the zoom.
  final double staffSpace;

  // One long line scrolled sideways, instead of lines down the page.
  final bool horizontal;

  // Scroll to keep the playhead in view while playing.
  final bool follow;

  // Whether going from this to other needs a new layout (anything but which
  // parts are hidden, or follow).
  bool engravesDifferently(ScoreViewOptionsEntity other) =>
      !setEquals(other.hiddenStaves, hiddenStaves) ||
      other.staffSpace != staffSpace ||
      other.horizontal != horizontal ||
      other.fingering != fingering ||
      !listEquals(other.noteNames, noteNames);

  ScoreViewOptionsEntity copyWith({
    Set<String>? hiddenParts,
    Set<int>? hiddenStaves,
    List<String>? Function()? noteNames,
    bool? fingering,
    double? staffSpace,
    bool? horizontal,
    bool? follow,
  }) {
    return ScoreViewOptionsEntity(
      hiddenParts: hiddenParts ?? this.hiddenParts,
      hiddenStaves: hiddenStaves ?? this.hiddenStaves,
      noteNames: noteNames == null ? this.noteNames : noteNames(),
      fingering: fingering ?? this.fingering,
      staffSpace: staffSpace ?? this.staffSpace,
      horizontal: horizontal ?? this.horizontal,
      follow: follow ?? this.follow,
    );
  }
}
