import 'dart:typed_data';

abstract interface class AudioSink {
  Duration get latency;

  void write(Int16List pcm);

  void close();
}

abstract interface class AudioOutput {
  Future<AudioSink> open();
}
