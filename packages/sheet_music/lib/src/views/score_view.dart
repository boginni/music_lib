import 'package:flutter/material.dart';

import '../controllers/score_trace_store.dart';
import '../components/score_all_hidden_component.dart';
import '../components/score_line_component.dart';
import '../components/score_lines_component.dart';
import '../controllers/score_view_controller.dart';
import '../controllers/score_view_store_state.dart';
import '../entities/parts_transition_entity.dart';
import '../entities/score_colors.dart';
import '../entities/score_marker_entity.dart';
import '../entities/score_playhead.dart';
import '../entities/scroll_target_entity.dart';

// Shows what ScoreViewController puts in its stores. Keeps only the
// animation that moves parts in and out, driven by the store's transition;
// it passes the playhead, the width and taps to the controller.
class ScoreView extends StatefulWidget {
  const ScoreView({
    super.key,
    required this.controller,
    required this.playhead,
    required this.colors,
    required this.onSeek,
    required this.allHiddenText,
    this.markers = const [],
    this.traces,
  });

  final ScoreViewController controller;
  final ScorePlayhead playhead;
  final ScoreColors colors;
  final ValueChanged<Duration> onSeek;
  final String allHiddenText;

  // Fixed cursors besides the playhead, drawn under it.
  final List<ScoreMarkerEntity> markers;

  // Strokes drawn over the notes, as they are played; none when null.
  final ScoreTraceStore? traces;

  @override
  State<ScoreView> createState() => _ScoreViewState();
}

class _ScoreViewState extends State<ScoreView>
    with SingleTickerProviderStateMixin {
  ScoreViewController get controller => widget.controller;

  late final _parts = AnimationController(
    vsync: this,
    duration: PartsTransitionEntity.duration,
  );

  @override
  void initState() {
    super.initState();
    _parts
      ..addListener(_onPartsMoved)
      ..addStatusListener(_onPartsDone);
    controller.store.addListener(_onStore);
    widget.playhead.addListener(_onPlayhead);
    // Built again mid-way: carry on from where the store says it got to.
    if (controller.store.state case ScoreViewStoreLaidOutState(
      transition: final t?,
    ) when t.started) {
      _parts.forward(from: t.time);
    }
  }

  @override
  void didUpdateWidget(ScoreView old) {
    super.didUpdateWidget(old);
    if (old.controller.store != controller.store) {
      old.controller.store.removeListener(_onStore);
      controller.store.addListener(_onStore);
    }
    if (old.playhead != widget.playhead) {
      old.playhead.removeListener(_onPlayhead);
      widget.playhead.addListener(_onPlayhead);
    }
  }

  @override
  void dispose() {
    controller.store.removeListener(_onStore);
    widget.playhead.removeListener(_onPlayhead);
    _parts.dispose();
    super.dispose();
  }

  void _onPartsMoved() => controller.moveParts(_parts.value);

  void _onPartsDone(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      controller.settleParts();
    }
  }

  void _onStore() {
    final transition = switch (controller.store.state) {
      ScoreViewStoreLaidOutState(:final transition) => transition,
      _ => null,
    };
    if (transition == null) {
      _parts.stop();
    } else if (!transition.started) {
      controller.startParts();
      _parts.forward(from: 0);
    }
    controller.showPlayhead(widget.playhead);
  }

  void _onPlayhead() {
    final sideways = controller.store.sideways;
    controller.showPlayhead(widget.playhead);
    final target = controller.follow(
      widget.playhead,
      sideways: sideways.hasClients
          ? SidewaysViewportEntity(
              offset: sideways.position.pixels,
              extent: sideways.position.viewportDimension,
              maxOffset: sideways.position.maxScrollExtent,
              moving: sideways.position.isScrollingNotifier.value,
            )
          : null,
    );
    switch (target) {
      case ScrollToSystemEntity(:final index):
        final context = controller.store.lineKey(index).currentContext;
        if (context != null) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.1,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
          );
        }
      case ScrollSidewaysEntity(:final offset):
        sideways.animateTo(
          offset,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      case null:
    }
  }

  void _onSeek(int system, double dx) {
    if (controller.seekAt(system, dx) case final at?) {
      widget.onSeek(at);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            controller.resize(constraints.maxWidth);
          }
        });
        return ValueListenableBuilder(
          valueListenable: controller.store,
          builder: (context, state, child) {
            final store = controller.store;
            return switch (state) {
              ScoreViewStoreInitialState() => const SizedBox.shrink(),
              ScoreViewStoreAllHiddenState() => ScoreAllHiddenComponent(
                text: widget.allHiddenText,
                colors: widget.colors,
              ),
              ScoreViewStoreLineState() => ScoreLineComponent(
                layout: state.layout,
                collapse: state.collapseOf(0),
                scroll: store.sideways,
                colors: widget.colors,
                playback: controller.playback,
                noteNames: store.options.noteNames,
                markers: widget.markers,
                traces: widget.traces,
                onTapAt: (dx) => _onSeek(0, dx),
              ),
              ScoreViewStoreLinesState() => ScoreLinesComponent(
                layout: state.layout,
                collapseOf: state.collapseOf,
                lineKeys: store.lineKey,
                colors: widget.colors,
                playback: controller.playback,
                noteNames: store.options.noteNames,
                markers: widget.markers,
                traces: widget.traces,
                onTapAt: _onSeek,
              ),
            };
          },
        );
      },
    );
  }
}
