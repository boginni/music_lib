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
        for (var i = 0; i < staves.length; i++)
          i == staff ? staves[i]._withElement(bar, element) : staves[i],
      ],
      groups: groups,
    );
  }

  ScoreEntity withoutParts(Set<String> parts) =>
      parts.isEmpty ? this : _withoutStaves((_, s) => parts.contains(s.part));

  ScoreEntity withoutStaves(Set<int> hidden) =>
      hidden.isEmpty ? this : _withoutStaves((i, _) => hidden.contains(i));

  ScoreEntity _withoutStaves(
    bool Function(int i, ScoreStaffEntity staff) leaves,
  ) {
    final keptIndexes = [
      for (var i = 0; i < staves.length; i++)
        if (!leaves(i, staves[i])) i,
    ];
    final index = {
      for (var newIndex = 0; newIndex < keptIndexes.length; newIndex++)
        keptIndexes[newIndex]: newIndex,
    };

    return ScoreEntity(
      sharps: sharps,
      beatsPerBar: beatsPerBar,
      bars: bars,
      staves: [for (final i in keptIndexes) staves[i]],
      groups: [
        for (final group in groups)
          if (group.where(index.containsKey).toList() case final keptGroup
              when keptGroup.isNotEmpty)
            [for (final i in keptGroup) index[i]!],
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
    final elements = [
      ...measures.elementAtOrNull(bar) ?? <ScoreElementEntity>[],
    ];
    final i = elements.indexWhere((e) => e.start > element.start);

    elements.insert(i < 0 ? elements.length : i, element);

    return ScoreStaffEntity(
      part: part,
      name: name,
      abbreviation: abbreviation,
      clef: clef,
      measures: [
        for (
          var barIndex = 0;
          barIndex < math.max(measures.length, bar + 1);
          barIndex++
        )
          barIndex == bar
              ? elements
              : measures.elementAtOrNull(barIndex) ?? const [],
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
