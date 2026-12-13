import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/entities/pcm_format.dart';
import '../domain/entities/playback_params_entity.dart';
import '../domain/contracts/audio_output.dart';

class PcmPlayer {
  PcmPlayer(this.output);

  final AudioOutput output;

  static const _rate = pcmSampleRate;
  static const _channels = pcmChannels;
  static const _writeAhead = _rate * 12 ~/ 100;
  static const _tick = Duration(milliseconds: 20);

  AudioSink? _sink;
  Timer? _timer;
  final _clock = Stopwatch();
  int _startFrame = 0;
  int _writtenFrame = 0;
  int _run = 0;

  Future<Duration> play(PlaybackParamsEntity params) async {
    stop();

    final run = _run;

    final sink = await output.open();

    if (run != _run) {
      sink.close();

      return sink.latency;
    }

    _sink = sink;
    _startFrame = params.fromFrame;
    _writtenFrame = _startFrame;
    _clock
      ..reset()
      ..start();

    _pumpSamples(params);
    _timer = Timer.periodic(_tick, (_) => _pumpSamples(params));

    return sink.latency;
  }

  Future<Duration> playBuffer(Int16List pcm, {void Function()? onEnd}) {
    final frames = pcm.length ~/ _channels;

    return play(
      PlaybackParamsEntity(
        fromFrame: 0,
        endFrame: () => frames,
        render: (startFrame, endFrame) => Int16List.sublistView(
          pcm,
          startFrame * _channels,
          endFrame * _channels,
        ),
        onFrame: (_) {},
        onEnd: onEnd ?? () {},
      ),
    );
  }

  void stop() {
    _run++;

    _timer?.cancel();

    _timer = null;

    _clock.stop();
    _sink?.close();
    _sink = null;
  }

  void _pumpSamples(PlaybackParamsEntity params) {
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
