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
        points: [
          ScoreTracePointRecord(quarters: 0, cents: 0),
          ScoreTracePointRecord(quarters: 3, cents: 0),
        ],
        color: red,
      );

      traces.traces = const [stroke];
      await tester.pump();

      expect(builds, before);
      final layout =
          (controller.store.state as ScoreViewStoreSuccessState).layout;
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

  testWidgets('given a trace drawn as dots '
      'when painted '
      'then its points show and nothing joins them', (tester) async {
    const red = Color(0xFFFF0000);
    final controller = ScoreViewController(
      store: ScoreViewStore(),
      playback: ScorePlaybackStore(),
    )..load(scoreFixture(bars: 4), timingFixture);
    final traces = ScoreTraceStore();
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RepaintBoundary(
              key: boundary,
              child: ScoreView(
                controller: controller,
                playhead: FakePlayhead(),
                colors: colorsFixture,
                onSeek: (_) {},
                allHiddenText: 'All hidden',
                traces: traces,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    const dots = ScoreTraceEntity(
      note: 72,
      points: [
        ScoreTracePointRecord(quarters: 0, cents: 0),
        ScoreTracePointRecord(quarters: 3, cents: 0),
      ],
      color: red,
      dots: true,
    );

    traces.traces = const [dots];
    await tester.pump();

    final layout =
        (controller.store.state as ScoreViewStoreSuccessState).layout;
    final [from, to] = layout.tracePaths(0, dots).single;
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final pixels = await tester.runAsync(() async {
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      Color at(Offset point) {
        final i = (point.dy.round() * image.width + point.dx.round()) * 4;
        return Color.fromARGB(
          bytes!.getUint8(i + 3),
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      }

      return [at(to), at(Offset((from.dx + to.dx) / 2, from.dy))];
    });
    bool reddish(Color c) => c.r > 0.5 && c.g < 0.2 && c.b < 0.2;
    expect(reddish(pixels!.first), isTrue);
    expect(reddish(pixels.last), isFalse);
  });
}
