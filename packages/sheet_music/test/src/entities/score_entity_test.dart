import 'package:sheet_music/sheet_music.dart';
import 'package:flutter_test/flutter_test.dart';

ScoreStaffEntity _staff(String part, [ClefEntity clef = ClefEntity.treble]) =>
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
          _staff('piano', ClefEntity.bass),
        ],
        groups: const [
          [0],
          [1, 2],
        ],
      );

      final shown = full.withoutStaves({1});

      expect(shown.staves.map((s) => (s.part, s.clef)), [
        ('violin', ClefEntity.treble),
        ('piano', ClefEntity.bass),
      ]);
      expect(shown.groups, [
        [0],
        [1],
      ]);
      expect(full.withoutStaves({}), same(full));
    },
  );
}
