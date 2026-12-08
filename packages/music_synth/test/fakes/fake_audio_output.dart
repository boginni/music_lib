import 'dart:typed_data';

import 'package:music_synth/music_synth.dart';

class FakeAudioOutput implements AudioOutput {
  final sink = FakeAudioSink();

  @override
  Future<AudioSink> open() async => sink;
}

class FakeAudioSink implements AudioSink {
  final written = <int>[];
  bool closed = false;

  @override
  Duration get latency => Duration.zero;

  @override
  void write(Int16List pcm) => written.addAll(pcm);

  @override
  void close() => closed = true;
}
