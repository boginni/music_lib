import 'package:flutter/material.dart';

import '../controllers/score_trace_store.dart';
import '../controllers/score_playback_store.dart';
import '../entities/collapse_entity.dart';
import '../entities/score_colors.dart';
import '../entities/score_marker_entity.dart';
import '../layout/score_layout.dart';
import 'score_system_component.dart';

class ScoreLinesComponent extends StatelessWidget {
  const ScoreLinesComponent({
    super.key,
    required this.layout,
    required this.collapseOf,
    required this.lineKeys,
    required this.colors,
    required this.playback,
    required this.onTapAt,
    this.noteNames,
    this.markers = const [],
    this.traces,
  });

  final ScoreLayout layout;
  final CollapseEntity? Function(int system) collapseOf;

  final GlobalKey Function(int system) lineKeys;
  final ScoreColors colors;
  final ScorePlaybackStore playback;
  final List<String>? noteNames;
  final List<ScoreMarkerEntity> markers;

  final ScoreTraceStore? traces;
  final void Function(int system, double dx) onTapAt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < layout.systems.length; i++)
          ScoreSystemComponent(
            key: lineKeys(i),
            layout: layout,
            index: i,
            collapse: collapseOf(i),
            colors: colors,
            playback: playback,
            noteNames: noteNames,
            markers: markers,
            traces: traces,
            onTapAt: (dx) => onTapAt(i, dx),
          ),
      ],
    );
  }
}
