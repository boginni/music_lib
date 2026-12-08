import 'package:flutter/material.dart';

import '../controllers/score_trace_store.dart';
import '../controllers/score_playback_store.dart';
import '../entities/collapse_entity.dart';
import '../entities/score_colors.dart';
import '../entities/score_marker_entity.dart';
import '../layout/score_layout.dart';
import 'painters/collapsing_painter.dart';
import 'painters/markers_painter.dart';
import 'painters/traces_painter.dart';
import 'painters/playback_painter.dart';
import 'painters/system_painter.dart';

// One line of the sheet: the engraving, and playback drawn over it.
class ScoreSystemComponent extends StatelessWidget {
  const ScoreSystemComponent({
    super.key,
    required this.layout,
    required this.index,
    required this.collapse,
    required this.colors,
    required this.playback,
    required this.onTapAt,
    this.noteNames,
    this.markers = const [],
    this.traces,
  });

  final ScoreLayout layout;
  final int index;
  final CollapseEntity? collapse;
  final ScoreColors colors;
  final ScorePlaybackStore playback;
  final List<String>? noteNames;
  final List<ScoreMarkerEntity> markers;

  // Strokes drawn over the notes, as they are played; none when null.
  final ScoreTraceStore? traces;

  // Pixels across the line.
  final ValueChanged<double> onTapAt;

  @override
  Widget build(BuildContext context) {
    final system = layout.systems[index];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => onTapAt(d.localPosition.dx),
      child: SizedBox(
        height: system.height - (collapse?.gone ?? 0),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The engraving never changes while playing: cache it.
            RepaintBoundary(
              child: CustomPaint(
                painter: CollapsingPainter(
                  SystemPainter(
                    layout,
                    system,
                    colors: colors,
                    noteNames: noteNames,
                  ),
                  collapse,
                  colors.paper,
                ),
              ),
            ),
            // Always there, so the layers keep their places as markers come
            // and go.
            CustomPaint(
              painter: CollapsingPainter(
                MarkersPainter(
                  layout: layout,
                  index: index,
                  markers: markers,
                ),
                collapse,
                colors.paper,
                fadeBands: false,
              ),
            ),
            if (traces case final traces?)
              CustomPaint(
                painter: CollapsingPainter(
                  TracesPainter(
                    layout: layout,
                    index: index,
                    traces: traces,
                    colors: colors,
                  ),
                  collapse,
                  colors.paper,
                  fadeBands: false,
                  repaint: traces,
                ),
              ),
            CustomPaint(
              painter: CollapsingPainter(
                PlaybackPainter(
                  layout: layout,
                  index: index,
                  playback: playback,
                  colors: colors,
                  noteNames: noteNames,
                ),
                collapse,
                colors.paper,
                // Nothing plays on a staff on its way out or in.
                fadeBands: false,
                repaint: playback,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
