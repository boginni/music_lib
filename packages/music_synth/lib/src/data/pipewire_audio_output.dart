import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../domain/contracts/audio_output.dart';
import '../domain/entities/pcm_format.dart';

// Linux: PipeWire's pw-play, so no native audio plugin is needed. Other
// platforms implement AudioOutput with their own player.
class PipeWireAudioOutput implements AudioOutput {
  const PipeWireAudioOutput();

  @override
  Future<AudioSink> open() async {
    final process = await Process.start('pw-play', [
      '--raw',
      '--rate',
      '${PcmFormat.sampleRate}',
      '--channels',
      '${PcmFormat.channels}',
      '--format',
      's16',
      '-',
    ]);
    unawaited(process.stdin.done.catchError((_) {}));
    return _PipeWireSink(process);
  }
}

class _PipeWireSink implements AudioSink {
  _PipeWireSink(this._process);

  final Process _process;

  // pw-play's default node latency.
  @override
  Duration get latency => const Duration(milliseconds: 100);

  @override
  void write(Int16List pcm) {
    _process.stdin.add(
      pcm.buffer.asUint8List(pcm.offsetInBytes, pcm.lengthInBytes),
    );
  }

  @override
  void close() => _process.kill();
}
