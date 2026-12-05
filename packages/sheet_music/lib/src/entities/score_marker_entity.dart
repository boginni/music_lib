import 'package:flutter/painting.dart';

// Whether a marker opens a span, drawn just before the notes at its time,
// or closes one, just after them.
enum ScoreMarkerKind { start, end }

// A fixed cursor on the sheet, besides the playhead, beside the notes at
// `quarters`: a loop's first and last notes, a bookmark.
class ScoreMarkerEntity {
  const ScoreMarkerEntity({
    required this.quarters,
    required this.color,
    this.kind = ScoreMarkerKind.start,
  });

  final double quarters;
  final Color color;
  final ScoreMarkerKind kind;

  @override
  bool operator ==(Object other) =>
      other is ScoreMarkerEntity &&
      other.quarters == quarters &&
      other.color == color &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(quarters, color, kind);
}
