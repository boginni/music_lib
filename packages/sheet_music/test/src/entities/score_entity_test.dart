import 'package:sheet_music/sheet_music.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/score_fixture.dart';

ScoreStaffEntity _staff(String part, [ClefEnum clef = ClefEnum.treble]) =>
    ScoreStaffEntity(
      part: part,
      name: part,
      abbreviation: part,
      clef: clef,
      measures: const [],
    );

void main() {
  const score = ScoreEntity(
    sharps: 0,
    beatsPerBar: 4,
    bars: 2,
    staves: [],
    groups: [],
  );

  test(
    'given a grand staff and other parts '
    'when some parts are left out '
    'then their staves go and the groups point at the staves left',
    () {
      final full = ScoreEntity(
        sharps: score.sharps,
        beatsPerBar: score.beatsPerBar,
        bars: score.bars,
        staves: [
          _staff('voice'),
          _staff('piano'),
          _staff('piano'),
          _staff('bass'),
        ],
        groups: const [
          [0],
          [1, 2],
          [3],
        ],
      );

      final shown = full.withoutParts({'voice'});

      expect(shown.staves.map((s) => s.part), ['piano', 'piano', 'bass']);
      expect(shown.groups, [
        [0, 1],
        [2],
      ]);
      expect(full.withoutParts({}), same(full));
      expect(full.withoutParts({'voice', 'piano', 'bass'}).staves, isEmpty);
    },
  );

  test(
    'given a grand staff beside another part '
    'when the top staff of the grand staff is left out '
    'then only it goes, and the groups follow',
    () {
      final full = ScoreEntity(
        sharps: score.sharps,
        beatsPerBar: score.beatsPerBar,
        bars: score.bars,
        staves: [
          _staff('violin'),
          _staff('piano'),
          _staff('piano', ClefEnum.bass),
        ],
        groups: const [
          [0],
          [1, 2],
        ],
      );

      final shown = full.withoutStaves({1});

      expect(shown.staves.map((s) => (s.part, s.clef)), [
        ('violin', ClefEnum.treble),
        ('piano', ClefEnum.bass),
      ]);
      expect(shown.groups, [
        [0],
        [1],
      ]);
      expect(full.withoutStaves({}), same(full));
    },
  );

  test(
    'given an empty score '
    'when elements are added out of order and past its end '
    'then the bars grow to hold them, each bar kept in time order',
    () {
      final score = emptyScoreFixture()
          .withElement(0, quarterFixture(9))
          .withElement(0, quarterFixture(8))
          .withElement(0, quarterFixture(1));

      final measures = score.staves.single.measures;
      expect(score.bars, 3);
      expect(measures, hasLength(3));
      expect(measures[0].map((e) => e.start), [1]);
      expect(measures[1], isEmpty);
      expect(measures[2].map((e) => e.start), [8, 9]);
    },
  );

  test('given an alto clef '
      'when middle C and the G above are placed '
      'then C sits on the middle line and G on the top line', () {
    const staff = ScoreStaffEntity(
      part: 'P1',
      name: 'Viola',
      abbreviation: 'Va.',
      clef: ClefEnum.alto,
      measures: [],
    );
    const c4 = ScoreNoteEntity(
      step: 0,
      octave: 4,
      alter: 0,
      accidental: '',
      tie: TieEnum.none,
    );
    const g4 = ScoreNoteEntity(
      step: 4,
      octave: 4,
      alter: 0,
      accidental: '',
      tie: TieEnum.none,
    );

    expect(staff.position(c4), 4);
    expect(staff.position(g4), 8);
  });
}
