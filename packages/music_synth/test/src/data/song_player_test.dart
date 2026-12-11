import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../fakes/fake_audio_output.dart';
import '../../fakes/fake_song_rendering.dart';

void main() {
  late FakeAudioOutput output;
  late SongPlayer player;

  setUp(() {
    output = FakeAudioOutput();
    player = SongPlayer(PcmPlayer(output));
  });
  tearDown(() => player.stop());

  Future<void> play(
    FakeSongRendering song, {
    int from = 0,
    void Function()? onEnd,
    void Function(Object error)? onError,
  }) => player.play(
    song,
    from: from,
    onFrame: (_) {},
    onEnd: onEnd ?? () {},
    onError: (e, _) => onError?.call(e),
  );

  test(
    'given a song longer than its first piece '
    'when it is played from a place in it '
    'then everything from there is heard in order, rendered in pieces',
    () async {
      const from = 1000;
      final song = FakeSongRendering(from + PcmFormat.sampleRate);
      final ended = Completer<void>();

      await play(song, from: from, onEnd: ended.complete);
      await ended.future.timeout(const Duration(seconds: 4));

      expect(song.asked.length, greaterThan(1));
      expect(output.sink.written, [
        for (var i = from * 2; i < song.frames * 2; i++)
          FakeSongRendering.sample(i),
      ]);
    },
  );

  test(
    'given a song still rendering its first piece '
    'when it is stopped '
    'then it never starts',
    () async {
      final gate = Completer<void>();
      final playing = play(FakeSongRendering(90000, gate: gate.future));

      player.stop();
      gate.complete();
      await playing;
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(output.sink.written, isEmpty);
    },
  );

  test(
    'given a song that breaks while playing '
    'when the next piece fails '
    'then it stops and says so',
    () async {
      final failed = Completer<Object>();

      await play(
        FakeSongRendering(PcmFormat.sampleRate * 10, failsAfter: 1),
        onError: failed.complete,
      );

      expect(
        await failed.future.timeout(const Duration(seconds: 2)),
        isStateError,
      );
      expect(output.sink.closed, isTrue);
    },
  );
}
