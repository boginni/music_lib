import 'package:flutter/painting.dart';
import 'package:sheet_music/sheet_music.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/score_fixture.dart';

ScoreEntity _score({int bars = 8}) => scoreFixture(bars: bars);

void main() {
  test('breaks lines on whole bars and fills the width', () {
    final layout = ScoreLayout.compute(_score(bars: 40), 800);

    expect(layout.systems.length, greaterThan(1));
    var next = 0;
    for (final s in layout.systems) {
      expect(s.firstBar, next);
      next = s.endBar;
      expect(s.right, lessThanOrEqualTo(800 + 1e-6));
      final qs = s.slots.map((e) => e.$1).toList();
      expect(qs, [...qs]..sort());
    }
    expect(next, 40);
    // Every line but the last is stretched to the full width.
    expect(layout.systems.first.right, closeTo(800, 1));
    // Staves line up: the same onset has the same x in every staff.
    final first = layout.systems.first;
    expect(
      first.elements[0].map((e) => e.x),
      first.elements[1].map((e) => e.x),
    );
    // Systems stack without gaps.
    expect(layout.systems[1].top, layout.systems[0].bottom);
  });

  test('ties point at the next note, also across lines', () {
    final layout = ScoreLayout.compute(_score(bars: 40), 800);
    final first = layout.systems[0];

    final half = first.elements[0][2];
    expect(half.tieToX, first.elements[0][3].x);
    expect(first.elements[0].last.tieToX, first.right);
    expect(layout.systems[1].elements[0].first.tieFromPreviousLine, isTrue);
  });

  test('finds the line and cursor position for a score position', () {
    final layout = ScoreLayout.compute(_score(bars: 40), 800);
    final second = layout.systems[1];
    final (q0, x0) = second.slots[0];
    final (q1, x1) = second.slots[1];

    expect(layout.systemAt(-1), -1);
    expect(layout.systemAt(second.startQ + 0.1), 1);
    expect(second.cursorX(q0), x0);
    expect(second.cursorX((q0 + q1) / 2), closeTo((x0 + x1) / 2, 1e-9));
    expect(second.quartersNear(x1 + 1), q1);
  });

  test('stems point toward the middle line, seconds sit side by side', () {
    final layout = ScoreLayout.compute(_score(), 2000);
    final system = layout.systems.first;

    // C6 above a treble staff: stem down. C3 low in a bass staff: up.
    expect(system.elements[0].first.stemUp, isFalse);
    expect(system.elements[1].first.stemUp, isTrue);
    // C2 below a bass staff: stem up.
    expect(system.elements[2].first.stemUp, isTrue);
    // The E/G chord is a third apart: no displaced heads.
    expect(system.elements[0][2].heads.every((h) => h.dx == 0), isTrue);
  });

  test(
    'given a start and an end marker on the same notes '
    'when they are placed '
    'then they stand either side of them, on their line only',
    () {
      final layout = ScoreLayout.compute(_score(bars: 40), 800);
      final second = layout.systems[1];
      final at = second.startQ + 1;
      const color = Color(0xFF000000);
      final gap = ScoreLayout.markerGap * layout.sp;

      final start = ScoreMarkerEntity(quarters: at, color: color);
      final end = ScoreMarkerEntity(
        quarters: at,
        color: color,
        kind: ScoreMarkerKindEnum.end,
      );

      expect(layout.markerX(0, start), isNull);
      expect(layout.markerX(1, start), closeTo(second.cursorX(at) - gap, 1e-9));
      expect(layout.markerX(1, end), closeTo(second.cursorX(at) + gap, 1e-9));
    },
  );

  test('given fingering on the left hand '
      'when it is laid out '
      'then that staff gets room for it on its outer side, below', () {
    final plain = _score();
    final fingered = ScoreEntity(
      sharps: plain.sharps,
      beatsPerBar: plain.beatsPerBar,
      bars: plain.bars,
      staves: [
        for (final (i, staff) in plain.staves.indexed)
          ScoreStaffEntity(
            part: staff.part,
            name: staff.name,
            abbreviation: staff.abbreviation,
            clef: staff.clef,
            measures: [
              for (final bar in staff.measures)
                [
                  for (final el in bar)
                    ScoreElementEntity(
                      start: el.start,
                      offset: el.offset,
                      duration: el.duration,
                      type: el.type,
                      dots: el.dots,
                      rest: el.rest,
                      notes: [
                        for (final n in el.notes)
                          i == 1 ? n.withFingering('5') : n,
                      ],
                    ),
                ],
            ],
          ),
      ],
      groups: plain.groups,
    );

    final without = ScoreLayout.compute(plain, 800).systems.first;
    final with_ = ScoreLayout.compute(fingered, 800).systems.first;

    expect(without.fingerBands, isNull);
    expect(
      ScoreLayout.compute(
        fingered,
        800,
        fingering: false,
      ).systems.first.fingerBands,
      isNull,
    );
    expect(with_.fingerBands![0], isNull);
    expect(with_.fingerBands![1]!.below, isTrue);
    expect(
      with_.staffTops[2] - with_.staffTops[1],
      greaterThan(without.staffTops[2] - without.staffTops[1]),
    );
  });
}
