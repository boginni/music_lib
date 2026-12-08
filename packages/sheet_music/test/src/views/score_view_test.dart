import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fakes/fake_playhead.dart';
import '../../fixtures/score_fixture.dart';

void main() {
  final score = scoreFixture(bars: 4);
  const piano = 'piano';

  Future<ScoreViewController> pumpScore(WidgetTester tester) async {
    final controller = ScoreViewController(
      store: ScoreViewStore(),
      playback: ScorePlaybackStore(),
    )..load(score, timingFixture);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ScoreView(
              controller: controller,
              playhead: FakePlayhead(),
              colors: colorsFixture,
              onSeek: (_) {},
              allHiddenText: 'All hidden',
            ),
          ),
        ),
      ),
    );
    // The first frame measures the width; the sheet follows.
    await tester.pump();
    return controller;
  }

  void hide(ScoreViewController controller, Set<String> parts) =>
      controller.setOptions(
        const ScoreViewOptionsEntity().copyWith(hiddenParts: parts),
      );

  double height(WidgetTester tester) =>
      tester.getSize(find.byType(ScoreView)).height;

  testWidgets(
    'given a sheet '
    'when a part is hidden, then shown again '
    'then it fades and closes up over a moment (not at once), and opens '
    'back the same way',
    (tester) async {
      final controller = await pumpScore(tester);
      final full = height(tester);

      hide(controller, {piano});
      await tester.pump();
      // Fading: still taking its room.
      await tester.pump(const Duration(milliseconds: 100));
      expect(height(tester), full);
      // Closing up.
      await tester.pump(const Duration(milliseconds: 250));
      final closing = height(tester);
      expect(closing, lessThan(full));
      await tester.pumpAndSettle();
      final without = height(tester);
      expect(without, lessThan(closing));

      hide(controller, {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final opening = height(tester);
      expect(opening, greaterThan(without));
      expect(opening, lessThan(full));
      await tester.pumpAndSettle();
      expect(height(tester), full);
    },
  );

  testWidgets(
    'given a sheet '
    'when every part is hidden '
    'then it says so at once',
    (tester) async {
      final controller = await pumpScore(tester);
      hide(controller, partsFixture.toSet());
      await tester.pump();
      expect(find.text('All hidden'), findsOneWidget);
    },
  );

  testWidgets(
    'given a part fading out '
    'when the view is taken away and built again mid-way '
    'then it carries on from the store and closes up',
    (tester) async {
      final controller = await pumpScore(tester);
      final full = height(tester);
      hide(controller, {piano});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox());
      expect(
        (controller.store.state as ScoreViewStoreLaidOutState)
            .transition
            ?.started,
        isTrue,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScoreView(
                controller: controller,
                playhead: FakePlayhead(),
                colors: colorsFixture,
                onSeek: (_) {},
                allHiddenText: 'All hidden',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        (controller.store.state as ScoreViewStoreLaidOutState).transition,
        isNull,
      );
      expect(height(tester), lessThan(full));
    },
  );

  testWidgets(
    'given the score on one line scrolled sideways '
    'when the view is taken away and built again '
    'then it is where it was left',
    (tester) async {
      final controller =
          ScoreViewController(
            store: ScoreViewStore(),
            playback: ScorePlaybackStore(),
          )..load(
            scoreFixture(bars: 12),
            timingFixture,
            options: const ScoreViewOptionsEntity(horizontal: true),
          );
      Widget sheet() => MaterialApp(
        home: Scaffold(
          body: ScoreView(
            controller: controller,
            playhead: FakePlayhead(),
            colors: colorsFixture,
            onSeek: (_) {},
            allHiddenText: 'All hidden',
          ),
        ),
      );
      await tester.pumpWidget(sheet());
      await tester.pump();
      controller.store.sideways.jumpTo(200);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(sheet());
      await tester.pump();

      expect(controller.store.sideways.offset, 200);
    },
  );
}
