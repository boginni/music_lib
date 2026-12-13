import 'package:flutter/foundation.dart';

import '../../domain/contracts/media_playback.dart';
import '../../domain/entities/media_entity.dart';

class MediaPlayerStore extends ChangeNotifier {
  MediaEntity? _media;
  MediaPlayback? _playback;
  bool _playing = false;
  Object? _failure;

  /// Apart from the rest, as it moves many times a second.
  final position = ValueNotifier(Duration.zero);

  MediaEntity? get media => _media;

  MediaPlayback? get playback => _playback;

  bool get playing => _playing;

  Object? get failure => _failure;

  bool get loading => _media != null && _playback == null && _failure == null;

  Duration get length => _playback?.length ?? Duration.zero;

  void update({
    required MediaEntity? media,
    MediaPlayback? playback,
    bool playing = false,
    Object? failure,
  }) {
    _media = media;

    _playback = playback;

    _playing = playing;
    _failure = failure;
    notifyListeners();
  }

  @override
  void dispose() {
    position.dispose();
    super.dispose();
  }
}
