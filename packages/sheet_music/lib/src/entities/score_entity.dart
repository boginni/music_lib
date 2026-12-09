import 'dart:math' as math;

import 'clef_enum.dart';
import 'tie_enum.dart';

class ScoreEntity {
  final int sharps;
  final int beatsPerBar;
  final int bars;
  final List<ScoreStaffEntity> staves;

  final List<List<int>> groups;

  const ScoreEntity({
    required this.sharps,
    required this.beatsPerBar,
    required this.bars,
    required this.staves,
    required this.groups,
  });

  ScoreEntity withElement(int staff, ScoreElementEntity element) {
    final bar = (element.start / beatsPerBar).floor();
    return ScoreEntity(
      sharps: sharps,
      beatsPerBar: beatsPerBar,
      bars: math.max(bars, bar + 1),
      staves: [
        for (final (i, s) in staves.indexed)
          i == staff ? s._withElement(bar, element) : s,
      ],
      groups: groups,
    );
  }

  ScoreEntity withoutParts(Set<String> parts) =>
      parts.isEmpty ? this : _without((_, s) => parts.contains(s.part));

  ScoreEntity withoutStaves(Set<int> hidden) =>
      hidden.isEmpty ? this : _without((i, _) => hidden.contains(i));

  ScoreEntity _without(bool Function(int i, ScoreStaffEntity staff) leaves) {
    final kept = [
      for (final (i, staff) in staves.indexed)
        if (!leaves(i, staff)) i,
    ];
    final index = {for (final (n, old) in kept.indexed) old: n};
    return ScoreEntity(
      sharps: sharps,
      beatsPerBar: beatsPerBar,
      bars: bars,
      staves: [for (final i in kept) staves[i]],
      groups: [
        for (final g in groups)
          if (g.where(index.containsKey).toList() case final left
              when left.isNotEmpty)
            [for (final i in left) index[i]!],
      ],
    );
  }
}

class ScoreStaffEntity {
  final String part;
  final String name;
  final String abbreviation;
  final ClefEnum clef;

  final List<List<ScoreElementEntity>> measures;

  const ScoreStaffEntity({
    required this.part,
    required this.name,
    required this.abbreviation,
    required this.clef,
    required this.measures,
  });

  int position(ScoreNoteEntity note) => note.diatonic - clef.bottomLine;

  ScoreStaffEntity _withElement(int bar, ScoreElementEntity element) {
    final at = [...measures.elementAtOrNull(bar) ?? <ScoreElementEntity>[]];
    final i = at.indexWhere((e) => e.start > element.start);
    at.insert(i < 0 ? at.length : i, element);
    return ScoreStaffEntity(
      part: part,
      name: name,
      abbreviation: abbreviation,
      clef: clef,
      measures: [
        for (var b = 0; b < math.max(measures.length, bar + 1); b++)
          b == bar ? at : measures.elementAtOrNull(b) ?? const [],
      ],
    );
  }
}

class ScoreElementEntity {
  final double start;

  final double offset;
  final double duration;

  final String type;
  final int dots;
  final bool rest;

  final List<ScoreNoteEntity> notes;

  const ScoreElementEntity({
    required this.start,
    required this.offset,
    required this.duration,
    required this.type,
    required this.dots,
    required this.rest,
    required this.notes,
  });

  double get end => start + duration;
}

class ScoreNoteEntity {
  final int step;
  final int octave;
  final int alter;

  final String accidental;
  final TieEnum tie;

  final bool cross;

  final String? fingering;

  const ScoreNoteEntity({
    required this.step,
    required this.octave,
    required this.alter,
    required this.accidental,
    required this.tie,
    this.cross = false,
    this.fingering,
  });

  ScoreNoteEntity withFingering(String? fingering) => ScoreNoteEntity(
    step: step,
    octave: octave,
    alter: alter,
    accidental: accidental,
    tie: tie,
    cross: cross,
    fingering: fingering,
  );

  int get diatonic => octave * 7 + step;

  bool get tiesForward => tie == TieEnum.start || tie == TieEnum.continued;

  bool get tiedFromBefore => tie == TieEnum.stop || tie == TieEnum.continued;
}
