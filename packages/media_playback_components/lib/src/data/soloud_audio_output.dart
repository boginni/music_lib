import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:music_synth/music_synth.dart';

// For apps that already play through SoLoud, and wherever there is no PipeWire.
class SoLoudAudioOutput implements AudioOutput {
  const SoLoudAudioOutput(this.soloud);

  final SoLoud soloud;

  @override
  Future<AudioSink> open() async {
    if (!soloud.isInitialized) {
      await soloud.init();
    }
    final source = soloud.setBufferStream(
      bufferingType: BufferingType.released,
      bufferingTimeNeeds: 0.05,
      sampleRate: PcmFormat.sampleRate,
      channels: Channels.stereo,
    );
    final handle = soloud.play(source);
    soloud.setProtectVoice(handle, true);
    return _SoLoudSink(soloud, source);
  }
}

class _SoLoudSink implements AudioSink {
  const _SoLoudSink(this._soloud, this._source);

  final SoLoud _soloud;
  final AudioSource _source;

  @override
  Duration get latency => const Duration(milliseconds: 50);

  @override
  void write(Int16List pcm) {
    if (_soloud.isInitialized) {
      _soloud.addAudioDataStream(
        _source,
        pcm.buffer.asUint8List(pcm.offsetInBytes, pcm.lengthInBytes),
      );
    }
  }

  @override
  void close() {
    if (_soloud.isInitialized) {
      unawaited(_soloud.disposeSource(_source));
    }
  }
}
