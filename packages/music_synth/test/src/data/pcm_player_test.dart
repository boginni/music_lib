import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../fakes/fake_audio_output.dart';

void main() {
  test(
    'given a short buffer '
    'when it is played '
    'then all of it reaches the output and the end is reported',
    () async {
      final output = FakeAudioOutput();
      final player = PcmPlayer(output);
      final pcm = Int16List.fromList(
        List.generate(PcmFormat.sampleRate ~/ 20 * 2, (i) => i % 100),
      );
      final ended = Completer<void>();

      await player.playBuffer(pcm, onEnd: ended.complete);
      await ended.future.timeout(const Duration(seconds: 2));

      expect(output.sink.written, pcm);
      expect(output.sink.closed, isTrue);
    },
  );
}
