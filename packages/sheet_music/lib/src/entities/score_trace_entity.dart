import 'package:flutter/painting.dart';

import 'score_trace_placement_enum.dart';
import 'records/score_trace_point_record.dart';

class ScoreTraceEntity {
  const ScoreTraceEntity({
    required this.note,
    required this.points,
    this.color,
    this.part,
    this.semitone = 1,
    this.placement = ScoreTracePlacementEnum.nearestNote,
    this.smooth = true,
    this.dots = false,
  });

  final int note;
  final List<ScoreTracePointRecord> points;
  final Color? color;
  final String? part;
  final double semitone;
  final ScoreTracePlacementEnum placement;
  final bool smooth;

  /// Each point drawn alone, nothing joining them.
  final bool dots;
}
