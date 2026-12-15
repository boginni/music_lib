import 'dart:async';
import 'dart:typed_data';

import 'package:platform_io/platform_io.dart';

import '../domain/contracts/audio_output.dart';
import '../domain/entities/pcm_format.dart';

class PipeWireAudioOutput implements AudioOutput {
  const PipeWireAudioOutput({this.processes});

  /// Null for this platform's.
  final ProcessDatasource? processes;

  @override
  Future<AudioSink> open() async {
    final process = await (processes ?? ProcessDatasource.forThisPlatform())
        .start('pw-play', [
          '--raw',
          '--rate',
          '$pcmSampleRate',
          '--channels',
          '$pcmChannels',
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

  final StartedProcessEntity _process;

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
