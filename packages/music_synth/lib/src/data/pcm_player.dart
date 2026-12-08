import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/entities/pcm_format.dart';
import '../domain/entities/playback_params_entity.dart';
import '../domain/contracts/audio_output.dart';

// Writes only ~120 ms ahead of what is heard, so changes to what render()
// returns (a mixer, a mute) are heard almost at once.
class PcmPlayer {
  PcmPlayer(this.output);

  final AudioOutput output;

  static const _rate = PcmFormat.sampleRate;
  static const _channels = PcmFormat.channels;
  static const _writeAhead = _rate * 12 ~/ 100;
  static const _tick = Duration(milliseconds: 20);

  AudioSink? _sink;
  Timer? _timer;
  final _clock = Stopwatch();
  int _startFrame = 0;
  int _writtenFrame = 0;

  // Streams render()'s frames to the speakers; returns the output latency.
  Future<Duration> play(PlaybackParamsEntity params) async {
    stop();
    final sink = await output.open();
    _sink = sink;
    _startFrame = params.fromFrame;
    _writtenFrame = _startFrame;
    _clock
      ..reset()
      ..start();
    _pump(params);
    _timer = Timer.periodic(_tick, (_) => _pump(params));
    return sink.latency;
  }

  // Plays one finished buffer from the start.
  Future<Duration> playBuffer(Int16List pcm, {void Function()? onEnd}) {
    final frames = pcm.length ~/ _channels;
    return play(
      PlaybackParamsEntity(
        fromFrame: 0,
        endFrame: () => frames,
        render: (from, to) =>
            Int16List.sublistView(pcm, from * _channels, to * _channels),
        onFrame: (_) {},
        onEnd: onEnd ?? () {},
      ),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
    _sink?.close();
    _sink = null;
  }

  void _pump(PlaybackParamsEntity params) {
    final sink = _sink;
    if (sink == null) {
      return;
    }
    final end = params.endFrame();
    final elapsed = _clock.elapsedMicroseconds * _rate ~/ 1000000;
    final target = math.min(_startFrame + elapsed + _writeAhead, end);
    if (target > _writtenFrame) {
      sink.write(params.render(_writtenFrame, target));
      _writtenFrame = target;
    }
    final position = math.min(_startFrame + elapsed, end);
    if (position >= end) {
      stop();
      params.onEnd();
      return;
    }
    params.onFrame(position);
  }
}
