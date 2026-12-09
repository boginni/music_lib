import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fixtures/score_fixture.dart';

void main() {
  test(
    'given a score with no bars '
    'when it is laid out '
    'then it is one line with its staff and no bars',
    () {
      final layout = ScoreLayout.compute(emptyScoreFixture(), 800);

      final line = layout.systems.single;
      expect(line.staffTops, hasLength(1));
      expect(line.barLines, isEmpty);
      expect(line.endBar, 0);
      expect(line.right, line.musicX);
    },
  );

  test(
    'given a score with no bars on one line '
    'when it is laid out '
    'then it is one line too',
    () {
      final layout = ScoreLayout.compute(
        emptyScoreFixture(),
        800,
        singleLine: true,
      );

      expect(layout.systems, hasLength(1));
    },
  );

  test(
    'given trailing bars '
    'when a score is laid out '
    'then the blank bars follow its own, with nothing in them',
    () {
      final score = emptyScoreFixture().withElement(0, quarterFixture(0));

      final layout = ScoreLayout.compute(score, 4000, trailingBars: 3);

      final line = layout.systems.single;
      expect(line.endBar, 4);
      expect(line.endQ, 16);
      expect(line.elements[0], hasLength(1));
    },
  );

  test(
    'given blank bars to fill with '
    'when a short score is laid out on lines '
    'then blank bars fill its last line',
    () {
      final score = emptyScoreFixture().withElement(0, quarterFixture(0));

      final layout = ScoreLayout.compute(score, 800, fillWithBlankBars: true);

      final line = layout.systems.single;
      expect(line.endBar, greaterThan(1));
      expect(line.right, greaterThan(700));
      expect(line.right, lessThanOrEqualTo(800 + 1e-6));
    },
  );

  test(
    'given blank bars to fill with '
    'when a score with no bars is laid out on one line '
    'then blank bars reach the width of the view',
    () {
      final layout = ScoreLayout.compute(
        emptyScoreFixture(),
        800,
        singleLine: true,
        fillWithBlankBars: true,
      );

      expect(layout.systems.single.endBar, greaterThan(1));
      expect(layout.width, greaterThan(700));
      expect(layout.width, lessThanOrEqualTo(800 + 1e-6));
    },
  );
}
