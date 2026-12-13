import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fixtures/score_fixture.dart';

void main() {
  final layout = ScoreLayout.compute(scoreFixture(bars: 4), 800);

  Future<double> pumpLines(
    WidgetTester tester, {
    CollapseEntity? collapse,
    List<ScoreMarkerEntity> markers = const [],
  }) async {
    final keys = <GlobalKey>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 800,
              child: ScoreLinesComponent(
                layout: layout,
                collapseOf: (_) => collapse,
                lineKeys: (i) {
                  while (keys.length <= i) {
                    keys.add(GlobalKey());
                  }
                  return keys[i];
                },
                colors: colorsFixture,
                playback: ScorePlaybackStore(),
                markers: markers,
                onTapAt: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );
    return tester.getSize(find.byType(ScoreLinesComponent)).height;
  }

  testWidgets(
    'given a collapse injected half closed '
    'then each line is drawn shorter by half its bands, with no animation',
    (tester) async {
      final full = await pumpLines(tester);
      final half = await pumpLines(
        tester,
        collapse: const CollapseEntity(
          bands: [VerticalBandRecord(top: 0, bottom: 40)],
          fade: 1,
          shrink: 0.5,
        ),
      );

      expect(full - half, closeTo(20.0 * layout.systems.length, 0.01));
    },
  );

  testWidgets(
    'given lines drawn without markers '
    'when markers come and go '
    'then they are drawn without disturbing the playback layer',
    (tester) async {
      await pumpLines(tester);
      await pumpLines(
        tester,
        markers: const [
          ScoreMarkerEntity(quarters: 4, color: Color(0xFFFFFFFF)),
          ScoreMarkerEntity(
            quarters: 12,
            color: Color(0xFFFF0000),
            kind: ScoreMarkerKindEnum.end,
          ),
        ],
      );
      await pumpLines(tester);

      expect(tester.takeException(), isNull);
    },
  );
}
