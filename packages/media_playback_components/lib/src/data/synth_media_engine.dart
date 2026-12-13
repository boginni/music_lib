import 'package:music_synth/music_synth.dart';

import '../domain/contracts/media_engine.dart';
import '../domain/contracts/media_playback.dart';
import '../domain/contracts/song_reader.dart';
import '../domain/entities/media_entity.dart';
import 'midi_song_reader.dart';

class SynthMediaEngine implements MediaEngine {
  const SynthMediaEngine({
    required this.synth,
    required this.player,
    this.readers = const [MidiSongReader()],
  });

  /// Asked at each song, so a SoundFont chosen meanwhile is heard.
  final Future<SongSynth> Function() synth;
  final SongPlayer player;
  final List<SongReader> readers;

  @override
  bool supports(MediaEntity media) => readers.any((r) => r.supports(media));

  @override
  Future<MediaPlayback> open(MediaEntity media) async {
    final reader = readers.firstWhere((r) => r.supports(media));

    return _SongPlayback(await reader.open(media, await synth()), player);
  }
}

class _SongPlayback implements MediaPlayback {
  const _SongPlayback(this.song, this.player);

  static const _rate = pcmSampleRate;

  final SongRendering song;
  final SongPlayer player;

  @override
  Duration get length => _timeOf(song.frames);

  @override
  Future<void> play({
    required Duration from,
    required void Function(Duration position) onPosition,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
  }) => player.play(
    song,
    from: from.inMicroseconds * _rate ~/ Duration.microsecondsPerSecond,
    onFrame: (frame) => onPosition(_timeOf(frame)),
    onEnd: onEnd,
    onError: onError,
  );

  @override
  void stop() => player.stop();

  @override
  void close() {
    stop();
    song.close();
  }

  static Duration _timeOf(int frame) =>
      Duration(microseconds: frame * Duration.microsecondsPerSecond ~/ _rate);
}
