import 'package:flutter/foundation.dart';

import '../entities/score_trace_entity.dart';

// The strokes drawn over the sheet. They change as they are played, many
// times a second, so the sheet repaints them from here without being built
// again.
class ScoreTraceStore extends ChangeNotifier {
  List<ScoreTraceEntity> _traces = const [];

  List<ScoreTraceEntity> get traces => _traces;

  set traces(List<ScoreTraceEntity> value) {
    _traces = value;
    notifyListeners();
  }
}
