import 'package:flutter/foundation.dart';

import '../entities/score_trace_entity.dart';

class ScoreTraceStore extends ChangeNotifier {
  List<ScoreTraceEntity> _traces = const [];

  List<ScoreTraceEntity> get traces => _traces;

  set traces(List<ScoreTraceEntity> value) {
    _traces = value;
    notifyListeners();
  }
}
