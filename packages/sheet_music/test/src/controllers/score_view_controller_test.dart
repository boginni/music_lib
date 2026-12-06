import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fakes/fake_playhead.dart';
import '../../fixtures/score_fixture.dart';

void main() {
  late ScoreViewStore store;
  late ScorePlaybackStore playback;
  late ScoreViewController controller;

  ScoreViewStoreLaidOutState? laidOut() => switch (store.state) {
    final ScoreViewStoreLaidOutState state => state,
    _ => null,
  };

  void hide(Set<String> parts) => controller.setOptions(
    store.options.copyWith(hiddenParts: parts),
  );

  setUp(() {
    store = ScoreViewStore();
    playback = ScorePlaybackStore();
    controller = ScoreViewController(store: store, playback: playback)
      ..load(scoreFixture(bars: 12), timingFixture);
  });

  test(
    'given a loaded score '
    'when the width is known '
    'then it is laid out for it, and not again for the same width',
    () {
      expect(store.state, isA<ScoreViewStoreInitialState>());

      controller.resize(800);
      final layout = laidOut()?.layout;
      expect(layout?.width, 800);

      controller.resize(800);
      expect(laidOut()?.layout, same(layout));

      controller.resize(600);
      expect(laidOut()?.layout.width, 600);
    },
  );

  test(
    'given a laid-out score '
    'when another score loads '
    'then it is laid out at once at the same width',
    () {
      controller
        ..resize(800)
        ..load(scoreFixture(bars: 4), timingFixture);

      expect(laidOut()?.layout.width, 800);
      expect(laidOut()?.layout.score.bars, 4);
    },
  );

  test(
    'given a part being hidden '
    'then it stays laid out while it fades and closes up, and leaves the '
    'layout once settled',
    () {
      controller.resize(800);
      hide({'piano'});

      final moving = laidOut()!;
      expect(moving.transition?.hiding, isTrue);
      expect(store.laidOutWithout, isEmpty);
      expect(moving.layout.score.staves, hasLength(3));

      controller.moveParts(0.2);
      final fading = laidOut()!.collapseOf(0)!;
      expect(fading.fade, greaterThan(0));
      expect(fading.shrink, 0);

      controller.moveParts(0.9);
      expect(laidOut()!.collapseOf(0)!.shrink, greaterThan(0));

      controller.settleParts();
      expect(laidOut()?.transition, isNull);
      expect(store.laidOutWithout, {'piano'});
      expect(laidOut()?.layout.score.staves, hasLength(1));
    },
  );

  test(
    'given a hidden part being shown '
    'then it is laid out at once, closed, and opens as time runs',
    () {
      controller
        ..resize(800)
        ..setOptions(const ScoreViewOptionsEntity(hiddenParts: {'piano'}))
        ..settleParts();
      expect(laidOut()?.layout.score.staves, hasLength(1));

      hide({});
      expect(laidOut()?.layout.score.staves, hasLength(3));
      expect(laidOut()!.collapseOf(0)!.shrink, 1);

      controller.moveParts(1);
      expect(laidOut()!.collapseOf(0)!.fade, 0);
      controller.settleParts();
      expect(laidOut()?.transition, isNull);
      expect(laidOut()?.collapses, isEmpty);
    },
  );

  test(
    'given every part hidden at once '
    'then it settles without a transition and says all are hidden',
    () {
      controller.resize(800);
      hide(partsFixture.toSet());

      expect(store.state, isA<ScoreViewStoreAllHiddenState>());
    },
  );

  test(
    'given a laid-out score '
    'when it is set to one line and back '
    'then it is a line, then lines again',
    () {
      controller
        ..resize(800)
        ..setOptions(store.options.copyWith(horizontal: true));
      expect(store.state, isA<ScoreViewStoreLineState>());

      controller.setOptions(store.options.copyWith(horizontal: false));
      expect(store.state, isA<ScoreViewStoreLinesState>());
    },
  );

  test(
    'given a zoom change '
    'then it is laid out again at the new size, with no transition',
    () {
      controller
        ..resize(800)
        ..setOptions(store.options.copyWith(staffSpace: 12));

      expect(laidOut()?.layout.sp, 12);
      expect(laidOut()?.transition, isNull);
    },
  );

  group('playback', () {
    setUp(() => controller.resize(800));

    test(
      'given a stopped playhead at the start '
      'then nothing is drawn',
      () {
        controller.showPlayhead(FakePlayhead());
        expect(playback.frame, PlaybackFrameEntity.none);
      },
    );

    test(
      'given a note just struck '
      'then it is lit, glowing, with its names grown',
      () {
        // Bar 1 starts at 0.5 s back (lead 0.5): its first note at -0.5 s,
        // the chord on beat 3 at 0.5 s.
        controller.showPlayhead(FakePlayhead(seconds: 0.55, playing: true));

        final frame = playback.frame;
        expect(frame.system, 0);
        final chord = frame.marks.where((m) => m.element == 2).toList();
        expect(chord, isNotEmpty);
        expect(chord.first.glow, greaterThan(0));
        expect(chord.first.pop, greaterThan(1));
        expect(chord.first.fade, 0);
      },
    );

    test(
      'given a note just released '
      'then it fades back to ink',
      () {
        // Bar 2's first note (quarters 4..5) ends at 2 s.
        controller.showPlayhead(FakePlayhead(seconds: 2.1, playing: true));

        final fading = playback.frame.marks.where((m) => m.fade > 0);
        expect(fading, isNotEmpty);
        expect(fading.first.fade, lessThan(1));
        expect(fading.first.glow, 0);
      },
    );

    test(
      'given a playing playhead '
      'when it moves to another line '
      'then follow asks once to scroll to it',
      () {
        final layout = laidOut()!.layout;
        final second = layout.systems[1];
        final playhead = FakePlayhead(
          seconds: timingFixture.secondsAt(second.startQ + 0.1),
          playing: true,
        );

        expect(controller.follow(playhead), isA<ScrollToSystemEntity>());
        expect(controller.follow(playhead), isNull);
      },
    );

    test(
      'given follow off '
      'then it never scrolls',
      () {
        controller.setOptions(store.options.copyWith(follow: false));
        expect(
          controller.follow(FakePlayhead(seconds: 3, playing: true)),
          isNull,
        );
      },
    );

    test(
      'given a tap on the music '
      'then it seeks to the time under it',
      () {
        final system = laidOut()!.layout.systems.first;
        final at = controller.seekAt(0, system.cursorX(2));

        expect(at, isNotNull);
        expect(
          at!.inMicroseconds / 1e6,
          closeTo(timingFixture.secondsAt(2), 0.3),
        );
      },
    );
  });

  test(
    'given a laid-out grand staff and a bass '
    'when the bottom staves are hidden and shown again '
    'then only the top staff is laid out, then all of them, with no fade',
    () {
      controller.resize(800);

      controller.setOptions(
        store.options.copyWith(
          hiddenStaves: {1, 2},
        ),
      );
      expect(laidOut()?.layout.score.staves.map((s) => s.clef), [
        ClefEntity.treble,
      ]);
      expect(laidOut()?.transition, isNull);

      controller.setOptions(store.options.copyWith(hiddenStaves: {}));
      expect(laidOut()?.layout.score.staves, hasLength(3));
    },
  );
}
