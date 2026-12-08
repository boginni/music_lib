import 'package:flutter/painting.dart';

import 'score_trace_placement_enum.dart';

// A stroke drawn over the sheet: how a note, or a run of notes, was played
// (sung, bowed, struck), on the staff, through time. `points` are (quarter
// notes, cents from `note`), in time order, placed by `placement`, joined by
// a smooth curve or, without `smooth`, by straight lines. On the
// staff of `part` (any part when null) where `note` sits nearest the middle,
// in `color`, else its part's, else the sheet's sounding color.
class ScoreTraceEntity {
  const ScoreTraceEntity({
    required this.note,
    required this.points,
    this.color,
    this.part,
    this.semitone = 1,
    this.placement = ScoreTracePlacementEnum.nearestNote,
    this.smooth = true,
  });

  // The MIDI note the stroke is drawn about.
  final int note;
  final List<(double, double)> points;
  final Color? color;
  final String? part;
  final double semitone;
  final ScoreTracePlacementEnum placement;
  final bool smooth;
}
