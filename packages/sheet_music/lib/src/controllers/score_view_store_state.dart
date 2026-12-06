import '../entities/collapse_entity.dart';
import '../entities/parts_transition_entity.dart';
import '../layout/score_layout.dart';

sealed class ScoreViewStoreState {
  const ScoreViewStoreState();

  const factory ScoreViewStoreState.initial() = ScoreViewStoreInitialState;

  const factory ScoreViewStoreState.allHidden() = ScoreViewStoreAllHiddenState;

  const factory ScoreViewStoreState.line({
    required ScoreLayout layout,
    PartsTransitionEntity? transition,
    List<CollapseEntity?> collapses,
  }) = ScoreViewStoreLineState;

  const factory ScoreViewStoreState.lines({
    required ScoreLayout layout,
    PartsTransitionEntity? transition,
    List<CollapseEntity?> collapses,
  }) = ScoreViewStoreLinesState;
}

// Before there are both a score and a width.
final class ScoreViewStoreInitialState extends ScoreViewStoreState {
  const ScoreViewStoreInitialState();
}

final class ScoreViewStoreAllHiddenState extends ScoreViewStoreState {
  const ScoreViewStoreAllHiddenState();
}

sealed class ScoreViewStoreLaidOutState extends ScoreViewStoreState {
  const ScoreViewStoreLaidOutState({
    required this.layout,
    this.transition,
    this.collapses = const [],
  });

  final ScoreLayout layout;
  final PartsTransitionEntity? transition;

  // Per line of the layout, while a transition runs.
  final List<CollapseEntity?> collapses;

  CollapseEntity? collapseOf(int system) =>
      system < collapses.length ? collapses[system] : null;
}

// The whole score on one line that scrolls sideways.
final class ScoreViewStoreLineState extends ScoreViewStoreLaidOutState {
  const ScoreViewStoreLineState({
    required super.layout,
    super.transition,
    super.collapses,
  });
}

final class ScoreViewStoreLinesState extends ScoreViewStoreLaidOutState {
  const ScoreViewStoreLinesState({
    required super.layout,
    super.transition,
    super.collapses,
  });
}
