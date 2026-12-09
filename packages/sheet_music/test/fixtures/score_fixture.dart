import 'dart:ui';
import 'package:sheet_music/sheet_music.dart';

ScoreEntity scoreFixture({int bars = 8}) {
  List<List<ScoreElementEntity>> measures(int octave) => [
    for (var b = 0; b < bars; b++)
      [
        ScoreElementEntity(
          start: b * 4.0,
          offset: 0,
          duration: 1,
          type: 'quarter',
          dots: 0,
          rest: false,
          notes: [
            ScoreNoteEntity(
              step: 0,
              octave: octave,
              alter: 0,
              accidental: '',
              tie: b == 0 ? TieEnum.none : TieEnum.stop,
            ),
          ],
        ),
        ScoreElementEntity(
          start: b * 4.0 + 1,
          offset: 1,
          duration: 1,
          type: 'quarter',
          dots: 0,
          rest: true,
          notes: const [],
        ),
        ScoreElementEntity(
          start: b * 4.0 + 2,
          offset: 2,
          duration: 2,
          type: 'half',
          dots: 0,
          rest: false,
          notes: [
            ScoreNoteEntity(
              step: 4,
              octave: octave,
              alter: 1,
              accidental: '#',
              tie: TieEnum.start,
            ),
            ScoreNoteEntity(
              step: 6,
              octave: octave,
              alter: 0,
              accidental: '',
              tie: TieEnum.none,
            ),
          ],
        ),
      ],
  ];
  return ScoreEntity(
    sharps: -1,
    beatsPerBar: 4,
    bars: bars,
    staves: [
      ScoreStaffEntity(
        part: 'piano',
        name: 'Piano RH',
        abbreviation: 'Pno. RH',
        clef: ClefEnum.treble,
        measures: measures(5),
      ),
      ScoreStaffEntity(
        part: 'piano',
        name: 'Piano LH',
        abbreviation: 'Pno. LH',
        clef: ClefEnum.bass,
        measures: measures(3),
      ),
      ScoreStaffEntity(
        part: 'bass',
        name: 'Bass',
        abbreviation: 'Bass',
        clef: ClefEnum.bass8vb,
        measures: measures(2),
      ),
    ],
    groups: const [
      [0, 1],
      [2],
    ],
  );
}

const timingFixture = TimingEntity(
  bpm: 120,
  beatsPerBar: 4,
  lead: 0.5,
  steady: true,
);

const partsFixture = ['piano', 'bass', 'vocals'];

const colorsFixture = ScoreColors(
  ink: Color(0xFFDDDDDD),
  lines: Color(0xFF888888),
  parts: {
    'piano': Color(0xFF4488FF),
    'bass': Color(0xFFFF8844),
  },
);

ScoreEntity emptyScoreFixture() => const ScoreEntity(
  sharps: 0,
  beatsPerBar: 4,
  bars: 0,
  staves: [
    ScoreStaffEntity(
      part: 'piano',
      name: 'Piano',
      abbreviation: 'Pno.',
      clef: ClefEnum.treble,
      measures: [],
    ),
  ],
  groups: [
    [0],
  ],
);

ScoreElementEntity quarterFixture(double start, {int step = 0}) =>
    ScoreElementEntity(
      start: start,
      offset: start % 4,
      duration: 1,
      type: 'quarter',
      dots: 0,
      rest: false,
      notes: [
        ScoreNoteEntity(
          step: step,
          octave: 5,
          alter: 0,
          accidental: '',
          tie: TieEnum.none,
        ),
      ],
    );
