import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

import '../../fixtures/score_fixture.dart';

void main() {
  const red = Color(0xFFFF0000);

  group('given a piano and a bass', () {
    final layout = ScoreLayout.compute(scoreFixture(bars: 40), 800);
    final line = layout.systems.first;
    final head = line.elements[0][0].heads.single;

    test('when a C5 is traced in tune then it runs through the head', () {
      const trace = ScoreTraceEntity(
        note: 72,
        points: [(0, 0), (1, 0)],
        color: red,
      );

      final paths = layout.tracePaths(0, trace);

      expect(paths.single.length, 2);
      expect(paths.single.first.dx, line.cursorX(0));
      expect(
        paths.single.first.dy,
        line.staffTops[0] + (8 - head.position) * layout.sp / 2,
      );
    });

    test('when it is 30 cents sharp then it rises 0.3 of a space', () {
      const trace = ScoreTraceEntity(
        note: 72,
        points: [(0, 0), (0.5, 30)],
        color: red,
      );

      final [inTune, sharp] = layout.tracePaths(0, trace).single;

      expect(sharp.dy, closeTo(inTune.dy - 0.3 * layout.sp, 1e-9));
    });

    test('when it moves up a tone then it lands on the next head, '
        'half a space up, not two', () {
      const trace = ScoreTraceEntity(
        note: 72,
        points: [(0, 0), (0.5, 200)],
        color: red,
      );

      final [c, d] = layout.tracePaths(0, trace).single;

      expect(d.dy, closeTo(c.dy - layout.sp / 2, 1e-9));
    });

    test('when it runs past the line then it is cut there', () {
      final end = line.endQ;
      final trace = ScoreTraceEntity(
        note: 72,
        points: [(end - 1, 0), (end, 0), (end + 1, 0)],
        color: red,
      );

      expect(layout.tracePaths(0, trace).single.length, 1);
      expect(layout.tracePaths(1, trace).single.length, 2);
    });

    test('when placed at its pitch '
        'then a point a quarter tone over E5 sits a quarter of the way to F5, '
        'and C5 to D5 runs straight through C sharp', () {
      ScoreTraceEntity at(int note, double cents) => ScoreTraceEntity(
        note: note,
        points: [(0, 0), (0.5, cents)],
        color: red,
        placement: ScoreTracePlacementEnum.pitch,
      );
      final half = layout.sp / 2;

      final [e, eUp] = layout.tracePaths(0, at(76, 25)).single;
      final [c, d] = layout.tracePaths(0, at(72, 200)).single;
      final [_, cSharp] = layout.tracePaths(0, at(72, 100)).single;

      expect(eUp.dy, closeTo(e.dy - half / 4, 1e-9));
      expect(d.dy, closeTo(c.dy - half, 1e-9));
      expect(cSharp.dy, closeTo(c.dy - half / 2, 1e-9));
    });

    test('when the note is low then it goes on the staff it fits', () {
      const any = ScoreTraceEntity(note: 72, points: [], color: red);
      const low = ScoreTraceEntity(
        note: 48,
        points: [],
        color: red,
        part: 'piano',
      );
      const bass = ScoreTraceEntity(
        note: 36,
        points: [],
        color: red,
        part: 'bass',
      );
      const none = ScoreTraceEntity(
        note: 60,
        points: [],
        color: red,
        part: 'x',
      );

      expect(layout.traceStaff(any), 0);
      expect(layout.traceStaff(low), 1);
      expect(layout.traceStaff(bass), 2);
      expect(layout.traceStaff(none), isNull);
    });
  });

  test('given a black key when spelt then it follows the key signature', () {
    expect(ScoreLayout.traceDiatonic(61, sharps: 2), 28);
    expect(ScoreLayout.traceDiatonic(61, sharps: -1), 29);
    expect(ScoreLayout.traceDiatonic(60, sharps: 0), 28);
  });
}
