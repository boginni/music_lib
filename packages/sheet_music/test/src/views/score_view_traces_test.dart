import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fakes/fake_playhead.dart';
import '../../fixtures/score_fixture.dart';

void main() {
  testWidgets(
    'given a sheet with a trace store '
    'when a stroke is added '
    'then it is painted without the sheet being built again',
    (tester) async {
      const red = Color(0xFFFF0000);
      final controller = ScoreViewController(
        store: ScoreViewStore(),
        playback: ScorePlaybackStore(),
      )..load(scoreFixture(bars: 4), timingFixture);
      final traces = ScoreTraceStore();
      final boundary = GlobalKey();
      var builds = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RepaintBoundary(
                key: boundary,
                child: Builder(
                  builder: (context) {
                    builds++;
                    return ScoreView(
                      controller: controller,
                      playhead: FakePlayhead(),
                      colors: colorsFixture,
                      onSeek: (_) {},
                      allHiddenText: 'All hidden',
                      traces: traces,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final before = builds;
      const stroke = ScoreTraceEntity(
        note: 72,
        points: [(0, 0), (3, 0)],
        color: red,
      );

      traces.traces = const [stroke];
      await tester.pump();

      expect(builds, before);
      final layout =
          (controller.store.state as ScoreViewStoreLaidOutState).layout;
      final [from, to] = layout.tracePaths(0, stroke).single;
      final middle = Offset((from.dx + to.dx) / 2, from.dy);
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final pixel = await tester.runAsync(() async {
        final image = await render.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final at = (middle.dy.round() * image.width + middle.dx.round()) * 4;
        return Color.fromARGB(
          bytes!.getUint8(at + 3),
          bytes.getUint8(at),
          bytes.getUint8(at + 1),
          bytes.getUint8(at + 2),
        );
      });
      expect(pixel, red);
    },
  );
}
