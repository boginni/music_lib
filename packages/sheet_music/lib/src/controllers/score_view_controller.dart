import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../entities/collapse_entity.dart';
import '../entities/note_mark_entity.dart';
import '../entities/parts_transition_entity.dart';
import '../entities/playback_frame_entity.dart';
import '../entities/score_entity.dart';
import '../entities/score_playhead.dart';
import '../entities/score_view_options_entity.dart';
import '../entities/scroll_target_entity.dart';
import '../entities/timing_entity.dart';
import '../layout/score_layout.dart';
import 'score_playback_store.dart';
import 'score_view_store.dart';
import 'score_view_store_state.dart';
import '../entities/records/vertical_band_record.dart';

class ScoreViewController {
  const ScoreViewController({required this.store, required this.playback});

  final ScoreViewStore store;
  final ScorePlaybackStore playback;

  void load(
    ScoreEntity score,
    TimingEntity timing, {
    ScoreViewOptionsEntity options = const ScoreViewOptionsEntity(),
  }) {
    _layOutAgain(
      score: score,
      timing: timing,
      options: options,
      without: options.hiddenParts,
      transition: null,
    );
    playback
      ..frame = PlaybackFrameEntity.none
      ..followed = -1;
  }

  void update(ScoreEntity score, {TimingEntity? timing}) => _layOutAgain(
    score: score,
    timing: timing,
    without: store.laidOutWithout,
    transition: _laidOut?.transition,
    keepFollowing: true,
  );

  void setOptions(ScoreViewOptionsEntity options) {
    final score = store.score;

    if (score == null) {
      return;
    }

    final previousOptions = store.options;
    final previousHidden = previousOptions.hiddenParts;
    final nextHidden = options.hiddenParts;
    final hiding = nextHidden.difference(previousHidden);
    final showing = previousHidden.difference(nextHidden);

    if (options.engravesDifferently(previousOptions) ||
        (hiding.isNotEmpty && showing.isNotEmpty)) {
      return _settleOptions(options);
    }

    if (hiding.isNotEmpty) {
      if (score
          .withoutStaves(options.hiddenStaves)
          .withoutParts(nextHidden)
          .staves
          .isEmpty) {
        return _settleOptions(options);
      }

      return _layOutAgain(
        options: options,
        without: previousHidden,
        transition: PartsTransitionEntity(parts: hiding, hiding: true),
      );
    }

    if (showing.isNotEmpty) {
      return _layOutAgain(
        options: options,
        without: nextHidden,
        transition: PartsTransitionEntity(parts: showing, hiding: false),
      );
    }

    store.update(options: options);
  }

  void resize(double width) {
    if (store.state is! ScoreViewStoreInitialState &&
        ((store.options.horizontal && !store.options.fillWithBlankBars) ||
            store.width == width)) {
      return;
    }

    _layOutAgain(
      width: width,
      without: store.laidOutWithout,
      transition: _laidOut?.transition,
    );
  }

  void startParts() => _updateTransition((t) => t.copyWith(started: true));

  void moveParts(double time) =>
      _updateTransition((t) => t.copyWith(time: time));

  void settleParts() {
    final laidOut = _laidOut;
    final transition = laidOut?.transition;

    if (laidOut == null || transition == null) {
      return;
    }

    if (transition.hiding) {
      return _settleOptions(store.options);
    }

    store.update(state: _laidOutState(laidOut.layout, null));
  }

  void showPlayhead(ScorePlayhead playhead) {
    final frame = _playbackFrame(playhead);

    if (frame != playback.frame) {
      playback.frame = frame;
    }
  }

  ScrollTargetEntity? follow(
    ScorePlayhead playhead, {
    SidewaysViewportEntity? sideways,
  }) {
    final timing = store.timing;

    final state = store.state;

    if (state is! ScoreViewStoreSuccessState ||
        timing == null ||
        !playhead.playing ||
        !store.options.follow) {
      return null;
    }

    final quarters = timing.quartersAt(playhead.seconds);
    final layout = state.layout;

    if (state is ScoreViewStoreLineState) {
      return _followSideways(layout.systems.single, quarters, sideways);
    }

    final i = layout.systemAt(quarters);

    if (i < 0 || i == playback.followed) {
      return null;
    }

    playback.followed = i;

    return ScrollTargetEntity.system(i);
  }

  Duration? seekAt(int system, double dx) {
    final timing = store.timing;

    final quarters = _laidOut?.layout.systems
        .elementAtOrNull(system)
        ?.quartersNear(dx);

    if (timing == null || quarters == null) {
      return null;
    }

    final seconds = math.max(0.0, timing.secondsAt(quarters));

    return Duration(microseconds: (seconds * 1e6).round());
  }

  ScrollSidewaysEntity? _followSideways(
    SystemLayout system,
    double quarters,
    SidewaysViewportEntity? view,
  ) {
    if (view == null || view.moving) {
      return null;
    }

    final x = system.cursorX(quarters);

    if (x > view.offset + view.extent * 0.15 &&
        x < view.offset + view.extent * 0.75) {
      return null;
    }

    return ScrollSidewaysEntity(
      (x - view.extent * 0.25).clamp(0, math.max(0, view.maxOffset)),
    );
  }

  PlaybackFrameEntity _playbackFrame(ScorePlayhead playhead) {
    final layout = _laidOut?.layout;

    final timing = store.timing;

    final seconds = playhead.seconds;

    if (layout == null ||
        timing == null ||
        (seconds <= 0 && !playhead.playing)) {
      return PlaybackFrameEntity.none;
    }

    final quarters = timing.quartersAt(seconds);
    final index = layout.systemAt(quarters);

    if (index < 0 || quarters >= layout.systems[index].endQ) {
      return PlaybackFrameEntity.none;
    }

    final system = layout.systems[index];

    final glowFor = 0.3 * playhead.speed;

    final fadeFor = 0.25 * playhead.speed;
    final since = timing.quartersAt(math.max(0, seconds - fadeFor));

    final marks = <NoteMarkEntity>[];

    for (
      var staffIndex = 0;
      staffIndex < system.elements.length;
      staffIndex++
    ) {
      final staff = system.elements[staffIndex];

      for (var i = 0; i < staff.length; i++) {
        final element = staff[i].element;

        if (element.rest ||
            element.notes.isEmpty ||
            element.start > quarters ||
            element.end <= since) {
          continue;
        }

        final end = timing.secondsAt(element.end);

        if (seconds >= end) {
          final fade = Curves.easeOutCubic.transform(
            ((seconds - end) / fadeFor).clamp(0, 1),
          );

          if (fade < 1) {
            marks.add(
              NoteMarkEntity(staff: staffIndex, element: i, fade: fade),
            );
          }

          continue;
        }

        final age = seconds - timing.secondsAt(element.start);
        final glow = age < glowFor
            ? 1 - Curves.easeOutCubic.transform(age / glowFor)
            : 0.0;

        final struck = element.notes.any((n) => !n.tiedFromBefore);

        marks.add(
          NoteMarkEntity(
            staff: staffIndex,
            element: i,
            glow: glow,
            pop: struck ? 1 + 0.35 * glow : 1,
          ),
        );
      }
    }

    return PlaybackFrameEntity(system: index, quarters: quarters, marks: marks);
  }

  void _settleOptions(ScoreViewOptionsEntity options) => _layOutAgain(
    options: options,
    without: options.hiddenParts,
    transition: null,
  );

  void _layOutAgain({
    ScoreEntity? score,
    TimingEntity? timing,
    ScoreViewOptionsEntity? options,
    double? width,
    required Set<String> without,
    required PartsTransitionEntity? transition,
    bool keepFollowing = false,
  }) {
    final shownScore = score ?? store.score;

    final across = width ?? store.width;
    final view = options ?? store.options;
    final layout = shownScore == null || across == null
        ? null
        : ScoreLayout.compute(
            shownScore.withoutStaves(view.hiddenStaves).withoutParts(without),
            across,
            sp: view.staffSpace,
            noteNames: view.noteNames != null,
            fingering: view.fingering,
            singleLine: view.horizontal,
            trailingBars: view.trailingBars,
            fillWithBlankBars: view.fillWithBlankBars,
          );

    if (!keepFollowing) {
      playback.followed = -1;
    }

    store.update(
      score: score,
      timing: timing,
      options: options,
      width: width,
      laidOutWithout: without,
      state: switch (layout) {
        null => const ScoreViewStoreState.initial(),
        final ScoreLayout laid when laid.score.staves.isEmpty =>
          const ScoreViewStoreState.empty(),
        final ScoreLayout laid => _laidOutState(
          laid,
          transition,
          line: view.horizontal,
        ),
      },
    );
  }

  void _updateTransition(
    PartsTransitionEntity Function(PartsTransitionEntity t) change,
  ) {
    final laidOut = _laidOut;
    final transition = laidOut?.transition;

    if (laidOut == null || transition == null) {
      return;
    }

    store.update(state: _laidOutState(laidOut.layout, change(transition)));
  }

  ScoreViewStoreSuccessState? get _laidOut => switch (store.state) {
    final ScoreViewStoreSuccessState state => state,
    _ => null,
  };

  ScoreViewStoreSuccessState _laidOutState(
    ScoreLayout layout,
    PartsTransitionEntity? transition, {
    bool? line,
  }) {
    final collapses = _systemCollapses(layout, transition);

    return line ?? store.state is ScoreViewStoreLineState
        ? ScoreViewStoreLineState(
            layout: layout,
            transition: transition,
            collapses: collapses,
          )
        : ScoreViewStoreLinesState(
            layout: layout,
            transition: transition,
            collapses: collapses,
          );
  }

  static List<CollapseEntity?> _systemCollapses(
    ScoreLayout layout,
    PartsTransitionEntity? transition,
  ) {
    if (transition == null) {
      return const [];
    }

    return [
      for (final system in layout.systems)
        _systemCollapse(layout, system, transition),
    ];
  }

  static CollapseEntity? _systemCollapse(
    ScoreLayout layout,
    SystemLayout system,
    PartsTransitionEntity transition,
  ) {
    final staves = layout.score.staves;

    final tops = system.staffTops;
    final sp = layout.sp;

    double boundary(int i) => i == 0
        ? 0
        : i == tops.length
        ? system.height
        : (tops[i - 1] + 4 * sp + tops[i]) / 2;

    final bands = <VerticalBandRecord>[];

    for (var i = 0; i < staves.length; i++) {
      if (!transition.parts.contains(staves[i].part)) {
        continue;
      }

      var lastIndex = i;

      while (lastIndex + 1 < staves.length &&
          transition.parts.contains(staves[lastIndex + 1].part)) {
        lastIndex++;
      }

      bands.add(
        VerticalBandRecord(top: boundary(i), bottom: boundary(lastIndex + 1)),
      );
      i = lastIndex;
    }

    if (bands.isEmpty) {
      return null;
    }

    const share = PartsTransitionEntity.fadeShare;
    final gone = transition.gone;

    return CollapseEntity(
      bands: bands,
      fade: Curves.easeOut.transform((gone / share).clamp(0, 1)),
      shrink: Curves.easeInOut.transform(
        ((gone - share) / (1 - share)).clamp(0, 1),
      ),
    );
  }
}
