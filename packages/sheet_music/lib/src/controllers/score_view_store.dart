import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../entities/score_entity.dart';
import '../entities/score_view_options_entity.dart';
import '../entities/timing_entity.dart';
import 'score_view_store_state.dart';
import 'sideways_scroll_controller.dart';

class ScoreViewStore extends ChangeNotifier
    implements ValueListenable<ScoreViewStoreState> {
  ScoreViewStoreState _state = const ScoreViewStoreState.initial();
  ScoreEntity? _score;
  TimingEntity? _timing;
  ScoreViewOptionsEntity _options = const ScoreViewOptionsEntity();
  Set<String> _laidOutWithout = const {};
  double? _width;
  final _lineKeys = <GlobalKey>[];

  // The single sideways line's scroll.
  final ScrollController sideways = SidewaysScrollController();

  @override
  ScoreViewStoreState get value => _state;

  ScoreViewStoreState get state => _state;

  // What the app loaded; null until it loads one. The layout also waits
  // for the width, so neither alone moves the state on.
  ScoreEntity? get score => _score;

  TimingEntity? get timing => _timing;

  ScoreViewOptionsEntity get options => _options;

  // The hidden parts the layout is made without. It lags
  // options.hiddenParts while parts fade out.
  Set<String> get laidOutWithout => _laidOutWithout;

  // The view's width; null until it has been laid out once.
  double? get width => _width;

  // One per line, so a line can be scrolled into view. Nothing draws them,
  // so adding one tells no one.
  GlobalKey lineKey(int system) {
    while (_lineKeys.length <= system) {
      _lineKeys.add(GlobalKey());
    }
    return _lineKeys[system];
  }

  // Changes what is given, then tells listeners once.
  void update({
    ScoreViewStoreState? state,
    ScoreEntity? score,
    TimingEntity? timing,
    ScoreViewOptionsEntity? options,
    Set<String>? laidOutWithout,
    double? width,
  }) {
    _state = state ?? _state;
    _score = score ?? _score;
    _timing = timing ?? _timing;
    _options = options ?? _options;
    _laidOutWithout = laidOutWithout ?? _laidOutWithout;
    _width = width ?? _width;
    notifyListeners();
  }

  @override
  void dispose() {
    sideways.dispose();
    super.dispose();
  }
}
