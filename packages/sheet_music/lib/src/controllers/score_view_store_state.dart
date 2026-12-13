import '../entities/collapse_entity.dart';
import '../entities/parts_transition_entity.dart';
import '../layout/score_layout.dart';

sealed class ScoreViewStoreState {
  const ScoreViewStoreState();

  const factory ScoreViewStoreState.initial() = ScoreViewStoreInitialState;

  const factory ScoreViewStoreState.empty() = ScoreViewStoreEmptyState;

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

final class ScoreViewStoreInitialState extends ScoreViewStoreState {
  const ScoreViewStoreInitialState();
}

/// Every part is hidden.
final class ScoreViewStoreEmptyState extends ScoreViewStoreState {
  const ScoreViewStoreEmptyState();
}

sealed class ScoreViewStoreSuccessState extends ScoreViewStoreState {
  const ScoreViewStoreSuccessState({
    required this.layout,
    this.transition,
    this.collapses = const [],
  });

  final ScoreLayout layout;
  final PartsTransitionEntity? transition;

  final List<CollapseEntity?> collapses;

  CollapseEntity? collapseOf(int system) =>
      system < collapses.length ? collapses[system] : null;
}

final class ScoreViewStoreLineState extends ScoreViewStoreSuccessState {
  const ScoreViewStoreLineState({
    required super.layout,
    super.transition,
    super.collapses,
  });
}

final class ScoreViewStoreLinesState extends ScoreViewStoreSuccessState {
  const ScoreViewStoreLinesState({
    required super.layout,
    super.transition,
    super.collapses,
  });
}
