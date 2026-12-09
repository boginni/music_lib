import 'package:flutter/foundation.dart';

import '../entities/playback_frame_entity.dart';

class ScorePlaybackStore extends ChangeNotifier {
  PlaybackFrameEntity _frame = PlaybackFrameEntity.none;

  PlaybackFrameEntity get frame => _frame;

  set frame(PlaybackFrameEntity value) {
    _frame = value;
    notifyListeners();
  }

  int followed = -1;
}
