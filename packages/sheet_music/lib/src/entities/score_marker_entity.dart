import 'package:flutter/painting.dart';

import 'score_marker_kind_enum.dart';

// A fixed cursor on the sheet, besides the playhead, beside the notes at
// `quarters`: a loop's first and last notes, a bookmark.
class ScoreMarkerEntity {
  const ScoreMarkerEntity({
    required this.quarters,
    required this.color,
    this.kind = ScoreMarkerKindEnum.start,
  });

  final double quarters;
  final Color color;
  final ScoreMarkerKindEnum kind;

  @override
  bool operator ==(Object other) =>
      other is ScoreMarkerEntity &&
      other.quarters == quarters &&
      other.color == color &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(quarters, color, kind);
}
