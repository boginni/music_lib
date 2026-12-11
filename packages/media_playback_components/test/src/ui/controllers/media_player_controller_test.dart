import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_playback_components/media_playback_components.dart';

import '../../../fakes/fake_media_engine.dart';

void main() {
  const song = MediaEntity(path: '/music/song.mid', name: 'song.mid');
  const other = MediaEntity(path: '/music/other.mid', name: 'other.mid');

  late MediaPlayerStore store;
  late FakeMediaEngine engine;
  late MediaPlayerController player;

  setUp(() {
    store = MediaPlayerStore();
    engine = FakeMediaEngine();
    player = MediaPlayerController(store: store, engines: [engine]);
  });
  tearDown(() => store.dispose());

  test(
    'given a song playing '
    'when it is paused and played again '
    'then it goes on from the same place, without being opened again',
    () async {
      await player.toggle(song);
      engine.opened.single.moveTo(const Duration(seconds: 4));
      await player.toggle(song);
      expect(store.playing, isFalse);
      expect(engine.opened.single.sounding, isFalse);

      await player.toggle(song);

      expect(engine.opened.single.starts, [
        Duration.zero,
        const Duration(seconds: 4),
      ]);
    },
  );

  test(
    'given a song playing '
    'when another is started '
    'then the first is closed and the other plays from its start',
    () async {
      await player.toggle(song);
      engine.opened.single.moveTo(const Duration(seconds: 4));

      await player.toggle(other);

      expect(engine.opened.first.closed, isTrue);
      expect(engine.opened.last.starts, [Duration.zero]);
      expect(store.media, other);
    },
  );

  test(
    'given a song still opening '
    'when the player is stopped '
    'then it is closed once open, and never plays',
    () async {
      engine.gate = Completer();
      final opening = player.toggle(song);
      expect(store.loading, isTrue);

      player.stop();
      engine.gate!.complete();
      await opening;

      expect(engine.opened.single.closed, isTrue);
      expect(engine.opened.single.starts, isEmpty);
      expect(store.media, isNull);
    },
  );

  test(
    'given a song that can not be opened '
    'when it is played, then played again once it can '
    'then the failure shows, and goes',
    () async {
      engine.failure = 'broken';
      await player.toggle(song);
      expect(store.failure, isStateError);
      expect(store.loading, isFalse);

      engine.failure = null;
      await player.toggle(song);

      expect(store.failure, isNull);
      expect(store.playing, isTrue);
    },
  );

  test(
    'given a song playing '
    'when it ends '
    'then it is ready to play from its start',
    () async {
      await player.toggle(song);
      engine.opened.single.moveTo(const Duration(seconds: 10));
      engine.opened.single.end();

      expect(store.playing, isFalse);
      expect(store.position.value, Duration.zero);
    },
  );

  test(
    'given a song playing '
    'when a place past its end is sought '
    'then it plays from the place, kept inside the song',
    () async {
      await player.toggle(song);
      await player.seek(const Duration(seconds: 3));
      expect(engine.opened.single.starts.last, const Duration(seconds: 3));

      player.pause();
      await player.seek(const Duration(seconds: 30));

      expect(store.position.value, const Duration(seconds: 10));
    },
  );

  test('given a kind of file no engine plays then it is not supported', () {
    expect(player.supports(song), isTrue);
    expect(player.supports(MediaEntity.ofPath('/a/b.txt')), isFalse);
  });
}
