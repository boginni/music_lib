import '../../domain/contracts/media_engine.dart';
import '../../domain/contracts/media_playback.dart';
import '../../domain/entities/media_entity.dart';
import 'media_player_store.dart';

/// One player for all the media on screen: starting one stops the other.
class MediaPlayerController {
  const MediaPlayerController({required this.store, required this.engines});

  final MediaPlayerStore store;
  final List<MediaEngine> engines;

  bool supports(MediaEntity media) => engines.any((e) => e.supports(media));

  Future<void> toggle(MediaEntity media) async {
    if (store.media != media || store.failure != null) {
      return _openMedia(media);
    }

    if (store.playing) {
      return pause();
    }

    if (store.playback case final playback?) {
      await _playMedia(media, playback);
    }
  }

  void pause() {
    final playback = store.playback;

    if (playback == null || !store.playing) {
      return;
    }

    playback.stop();
    store.update(media: store.media, playback: playback);
  }

  Future<void> seek(Duration target) async {
    final media = store.media;

    final playback = store.playback;

    if (media == null || playback == null) {
      return;
    }

    final end = playback.length;

    store.position.value = target < Duration.zero
        ? Duration.zero
        : target > end
        ? end
        : target;

    if (store.playing) {
      await _playMedia(media, playback);
    }
  }

  void stop() {
    if (store.media == null) {
      return;
    }

    store.playback?.close();
    store.position.value = Duration.zero;
    store.update(media: null);
  }

  Future<void> _openMedia(MediaEntity media) async {
    store.playback?.close();
    store.position.value = Duration.zero;
    store.update(media: media);

    final MediaPlayback playback;

    try {
      playback = await engines.firstWhere((e) => e.supports(media)).open(media);
    } catch (e) {
      if (store.media == media && store.loading) {
        store.update(media: media, failure: e);
      }

      return;
    }

    if (store.media != media || !store.loading) {
      return playback.close();
    }

    await _playMedia(media, playback);
  }

  Future<void> _playMedia(MediaEntity media, MediaPlayback playback) async {
    bool current() => identical(store.playback, playback);

    void failed(Object error) {
      if (current()) {
        playback.close();

        store.update(media: media, failure: error);
      }
    }

    if (store.position.value >= playback.length) {
      store.position.value = Duration.zero;
    }

    store.update(media: media, playback: playback, playing: true);

    try {
      await playback.play(
        from: store.position.value,
        onPosition: (position) {
          if (current() && store.playing) {
            store.position.value = position;
          }
        },
        onEnd: () {
          if (current()) {
            store.position.value = Duration.zero;
            store.update(media: media, playback: playback);
          }
        },
        onError: (e, _) => failed(e),
      );
    } catch (e) {
      failed(e);
    }
  }
}
