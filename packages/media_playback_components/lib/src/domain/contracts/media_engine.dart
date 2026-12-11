import '../entities/media_entity.dart';
import 'media_playback.dart';

abstract interface class MediaEngine {
  bool supports(MediaEntity media);

  Future<MediaPlayback> open(MediaEntity media);
}
