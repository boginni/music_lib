import 'dart:math' as math;

import '../entities/clef_enum.dart';
import '../entities/score_entity.dart';
import '../entities/score_marker_entity.dart';
import '../entities/score_marker_kind_enum.dart';
import '../entities/score_trace_entity.dart';
import '../entities/score_trace_placement_enum.dart';
import 'package:flutter/painting.dart' show Offset;

// Where everything of a ScoreEntity goes at a given width. All lengths are in
// pixels; sp (one staff space, the gap between two staff lines) sets the
// zoom. Pure geometry, so it is computed once per width and drawn many times.
class ScoreLayout {
  ScoreLayout._(this.score, this.sp, this.width, this.systems);

  static ScoreLayout compute(
    ScoreEntity score,
    double width, {
    double sp = 8,
    bool noteNames = false,
    bool fingering = true,
    bool singleLine = false,
  }) {
    final m = _Metrics(score, sp, noteNames: noteNames, fingering: fingering);
    final bars = [for (var b = 0; b < score.bars; b++) m.bar(b)];
    final lineWidth = singleLine
        ? m.headerWidth(first: true) +
              bars.fold(0.0, (w, b) => w + b.naturalWidth) +
              sp
        : width;

    // Greedy line breaking on natural widths.
    final lines = <List<_Bar>>[];
    var line = <_Bar>[];
    var used = 0.0;
    for (final bar in bars) {
      final available =
          lineWidth - m.headerWidth(first: lines.isEmpty && line.isEmpty);
      if (line.isNotEmpty && used + bar.naturalWidth > available) {
        lines.add(line);
        line = [];
        used = 0;
      }
      line.add(bar);
      used += bar.naturalWidth;
    }
    if (line.isNotEmpty) lines.add(line);

    final systems = <SystemLayout>[];
    var top = 0.0;
    for (final (i, bars) in lines.indexed) {
      final system = m.system(
        bars,
        width: lineWidth,
        first: i == 0,
        last: i == lines.length - 1,
        top: top,
      );
      systems.add(system);
      top += system.height;
    }
    m.linkTies(systems);
    return ScoreLayout._(score, sp, lineWidth, systems);
  }

  final ScoreEntity score;
  final double sp;
  final double width;
  final List<SystemLayout> systems;

  double get height => systems.isEmpty ? 0 : systems.last.bottom;

  // Where `marker` is drawn on line `system`, or null when it is on
  // another: just before the notes at its time when it starts a span, just
  // after them when it ends one.
  double? markerX(int system, ScoreMarkerEntity marker) {
    final line = systems[system];
    final q = marker.quarters;
    if (q < line.startQ || q >= line.endQ) {
      return null;
    }
    final side = switch (marker.kind) {
      ScoreMarkerKindEnum.start => -1,
      ScoreMarkerKindEnum.end => 1,
    };
    return line.cursorX(q) + side * markerGap * sp;
  }

  // The stretches of `trace` on line `system`, as points: across at their
  // time, up and down from the note's head by how far off it they are.
  // None when it is on another line, or its part has no staff here.
  List<List<Offset>> tracePaths(int system, ScoreTraceEntity trace) {
    final line = systems[system];
    final points = trace.points;
    // Points run in time: a stroke wholly on other lines is skipped whole.
    if (points.isEmpty ||
        points.last.$1 < line.startQ ||
        points.first.$1 >= line.endQ) {
      return const [];
    }
    final staff = traceStaff(trace);
    if (staff == null) {
      return const [];
    }
    final clef = score.staves[staff].clef;
    final top = line.staffTops[staff] + 4 * sp;
    // At the head of the note nearest its pitch, bent from it by at most a
    // quarter tone: a stroke moving to the next note reaches that note's
    // head instead of overshooting it at the bend's scale.
    double y(double cents) {
      final pitch = trace.note + cents / 100;
      if (trace.placement == ScoreTracePlacementEnum.pitch) {
        final below = pitch.floor();
        final above = pitch - below;
        final position =
            tracePosition(below) +
            (tracePosition(below + 1) - tracePosition(below)) * above;
        return top - (position - clef.bottomLine) * sp / 2;
      }
      final nearest = pitch.round();
      final position =
          traceDiatonic(nearest, sharps: score.sharps) - clef.bottomLine;
      return top - position * sp / 2 - (pitch - nearest) * trace.semitone * sp;
    }

    final paths = <List<Offset>>[];
    var path = <Offset>[];
    for (final (q, cents) in points) {
      if (q < line.startQ || q >= line.endQ) {
        if (path.isNotEmpty) {
          paths.add(path);
          path = [];
        }
        continue;
      }
      path.add(
        Offset(line.cursorX(q), y(cents)),
      );
    }
    if (path.isNotEmpty) {
      paths.add(path);
    }
    return paths;
  }

  // The staff of the trace's part (of any part when it has none) on which
  // its note sits nearest the middle line; null when there is none.
  int? traceStaff(ScoreTraceEntity trace) {
    int? best;
    var bestDistance = double.infinity;
    for (final (i, staff) in score.staves.indexed) {
      if (staff.clef == ClefEnum.percussion ||
          (trace.part != null && staff.part != trace.part)) {
        continue;
      }
      final position =
          traceDiatonic(trace.note, sharps: score.sharps) -
          staff.clef.bottomLine;
      final distance = (position - 4).abs().toDouble();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }

  // A MIDI note's place on the staff in white-key steps (C4 = 28), a black
  // key halfway between its neighbours.
  static double tracePosition(int note) {
    const steps = <double>[0, 0.5, 1, 1.5, 2, 3, 3.5, 4, 4.5, 5, 5.5, 6];
    return (note ~/ 12 - 1) * 7 + steps[note % 12];
  }

  // A MIDI note's white-key index (C4 = 28), a black key spelt as the key
  // signature leans: sharp up from below, flat down from above.
  static int traceDiatonic(int note, {required int sharps}) {
    const bySharps = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
    const byFlats = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6];
    final step = (sharps >= 0 ? bySharps : byFlats)[note % 12];
    return (note ~/ 12 - 1) * 7 + step;
  }

  // Staff spaces from a notehead to a marker beside it: clear of the head
  // and of the playhead's band.
  static const markerGap = 1.4;

  int systemAt(double quarters) {
    var lo = 0;
    var hi = systems.length - 1;
    var found = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (systems[mid].startQ <= quarters) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }
}

class NameBand {
  const NameBand({
    required this.top,
    required this.bottom,
    required this.below,
  });

  final double top;
  final double bottom;
  final bool below;
}

class SystemLayout {
  SystemLayout({
    required this.firstBar,
    required this.endBar,
    required this.top,
    required this.height,
    required this.staffTops,
    required this.headerX,
    required this.musicX,
    required this.right,
    required this.barLines,
    required this.slots,
    required this.elements,
    required this.first,
    required this.startQ,
    required this.endQ,
    this.nameBands,
    this.fingerBands,
  });

  final List<NameBand?>? nameBands;

  // Where each staff's fingering goes; null when the line has none. Note
  // names, when shown, go past it.
  final List<NameBand?>? fingerBands;

  final int firstBar;
  final int endBar;

  final double top;
  final double height;
  double get bottom => top + height;

  final List<double> staffTops;

  final double headerX;

  final double musicX;
  final double right;

  final List<double> barLines;

  // Every onset on this line, in time order: (quarters, x of the noteheads).
  final List<(double, double)> slots;

  final List<List<ElementLayout>> elements;

  final bool first;

  final double startQ;
  final double endQ;

  double cursorX(double quarters) {
    if (slots.isEmpty) return musicX;
    var i = 0;
    while (i + 1 < slots.length && slots[i + 1].$1 <= quarters) {
      i++;
    }
    final (q0, x0) = slots[i];
    final (q1, x1) = i + 1 < slots.length ? slots[i + 1] : (endQ, right);
    if (quarters <= q0 || q1 <= q0) return x0;
    return x0 + (x1 - x0) * ((quarters - q0) / (q1 - q0)).clamp(0, 1);
  }

  double? quartersNear(double x) {
    double? best;
    var bestDx = double.infinity;
    for (final (q, sx) in slots) {
      final dx = (sx - x).abs();
      if (dx < bestDx) {
        bestDx = dx;
        best = q;
      }
    }
    return best;
  }
}

class ElementLayout {
  ElementLayout({
    required this.element,
    required this.x,
    required this.heads,
    required this.stemUp,
  });

  final ScoreElementEntity element;

  final double x;
  final List<HeadLayout> heads;
  final bool stemUp;

  // Where ties leaving this element end: the next element's x, or the end
  // of the line when it is on the next one.
  double? tieToX;

  bool tieFromPreviousLine = false;
}

class HeadLayout {
  const HeadLayout(this.note, this.position, this.dx, this.accidentalColumn);

  final ScoreNoteEntity note;

  // Half-spaces above the staff's bottom line.
  final int position;

  // Sideways shift (chords with seconds put one head on the other side).
  final double dx;

  // 0 = right next to the notehead, 1 = one column further left, ...
  final int accidentalColumn;
}

// --------------------------------------------------------------- internals

abstract final class Spacing {
  static const labelWidth = 6.0;
  static const clef = 3.6;
  static const keyAccidental = 1.0;
  static const timeSignature = 2.6;
  static const barPadStart = 1.4;
  static const barPadEnd = 0.8;
  static const accidental = 1.2;
  static const staffGap = 1.5;
  static const systemGap = 3.0;
  static const minAbove = 3.0;
  static const minBelow = 2.5;
  static const stem = 3.5;
  static const headWidth = 1.3;

  // Room after an onset whose shortest note lasts quarters.
  static double after(double quarters) => 1.5 + 2.2 * math.sqrt(quarters);
}

class _Bar {
  _Bar(this.index, this.onsets, this.naturalWidth);

  final int index;

  // Offset in bar (quarters) -> natural room before (accidentals) and after.
  final Map<double, (double, double)> onsets;
  final double naturalWidth;
}

class _Metrics {
  _Metrics(
    this.score,
    this.sp, {
    this.noteNames = false,
    this.fingering = true,
  });

  final ScoreEntity score;
  final double sp;
  final bool noteNames;
  final bool fingering;

  static const nameRow = 1.25;
  static const fingerRow = 1.05;

  double headerWidth({required bool first}) =>
      sp *
      (Spacing.labelWidth +
          Spacing.clef +
          score.sharps.abs() * Spacing.keyAccidental +
          (first ? Spacing.timeSignature : 0) +
          0.6);

  _Bar bar(int b) {
    final onsets = <double, (double, double)>{};
    for (final staff in score.staves) {
      if (b >= staff.measures.length) continue;
      for (final el in staff.measures[b]) {
        final before = el.notes.any((n) => n.accidental.isNotEmpty)
            ? Spacing.accidental * sp
            : 0.0;
        final after =
            Spacing.after(el.duration) * sp + (el.dots > 0 ? 0.6 * sp : 0);
        final (b0, a0) = onsets[el.offset] ?? (0.0, double.infinity);
        onsets[el.offset] = (math.max(b0, before), math.min(a0, after));
      }
    }
    if (onsets.isEmpty) onsets[0] = (0, Spacing.after(4) * sp);
    final natural =
        (Spacing.barPadStart + Spacing.barPadEnd) * sp +
        onsets.values.fold(0.0, (w, o) => w + o.$1 + o.$2);
    return _Bar(b, onsets, natural);
  }

  (double, double, double, bool) _extent(
    ScoreStaffEntity staff,
    List<_Bar> bars,
  ) {
    var hi = 8;
    var lo = 0;
    final named = noteNames && staff.clef != ClefEnum.percussion;
    var rows = 0; // the most names stacked over one chord
    var fingered = 0; // the most fingers stacked over one chord
    for (final bar in bars) {
      if (bar.index >= staff.measures.length) continue;
      for (final el in staff.measures[bar.index]) {
        rows = math.max(rows, el.notes.length);
        if (fingering) {
          fingered = math.max(
            fingered,
            el.notes.where((n) => n.fingering != null).length,
          );
        }
        for (final n in el.notes) {
          final p = staff.position(n);
          hi = math.max(hi, p);
          lo = math.min(lo, p);
        }
      }
    }
    // Stems reach ~3.5 spaces past the heads: names clear them.
    final clear = (named && rows > 0) || fingered > 0 ? 3.6 : 1.5;
    return (
      sp * math.max(Spacing.minAbove, (hi - 8) / 2 + clear),
      sp * math.max(Spacing.minBelow, -lo / 2 + clear),
      (named ? sp * (rows * nameRow + 0.3) : 0.0) +
          (fingered > 0 ? sp * (fingered * fingerRow + 0.2) : 0.0),
      fingered > 0,
    );
  }

  Set<int> get _namesBelow => {
    for (final g in score.groups)
      if (g.length > 1) g.last,
  };

  SystemLayout system(
    List<_Bar> bars, {
    required double width,
    required bool first,
    required bool last,
    required double top,
  }) {
    // Vertical: each staff gets the room its notes need.
    final staffTops = <double>[];
    final nameBands = <NameBand?>[];
    var fingered = false;
    final namesBelow = _namesBelow;
    var y = 0.0;
    for (final (i, staff) in score.staves.indexed) {
      final (above, below, names, fingers) = _extent(staff, bars);
      fingered = fingered || fingers;
      final under = namesBelow.contains(i);
      final roomAbove = above + (under ? 0 : names);
      y += i == 0 ? roomAbove : roomAbove + Spacing.staffGap * sp;
      staffTops.add(y);
      final bottomLine = y + 4 * sp;
      nameBands.add(
        names == 0
            ? null
            : under
            ? NameBand(
                top: bottomLine + below,
                bottom: bottomLine + below + names,
                below: true,
              )
            : NameBand(top: y - above - names, bottom: y - above, below: false),
      );
      y = bottomLine + below + (under ? names : 0);
    }
    final height = y + Spacing.systemGap * sp;

    // Horizontal: stretch the room after each onset to fill the line (the
    // last line only if it is nearly full anyway).
    final headerX = Spacing.labelWidth * sp;
    final musicX = headerWidth(first: first);
    final natural = bars.fold(0.0, (w, b) => w + b.naturalWidth);
    final stretchable = bars.fold(
      0.0,
      (w, b) => w + b.onsets.values.fold(0.0, (s, o) => s + o.$2),
    );
    final spare = width - musicX - natural;
    final stretch = last && spare > 0.3 * (width - musicX)
        ? 1.0
        : math.max(0.5, 1 + spare / stretchable);

    final slots = <(double, double)>[];
    final barLines = <double>[];
    var x = musicX;
    for (final bar in bars) {
      x += Spacing.barPadStart * sp;
      final offsets = bar.onsets.keys.toList()..sort();
      for (final o in offsets) {
        final (before, after) = bar.onsets[o]!;
        x += before;
        slots.add((bar.index * score.beatsPerBar + o, x + sp * 0.65));
        x += after * stretch;
      }
      x += Spacing.barPadEnd * sp;
      barLines.add(x);
    }
    final xAt = {for (final (q, sx) in slots) q: sx};

    final elements = [
      for (final staff in score.staves)
        [
          for (final bar in bars)
            if (bar.index < staff.measures.length)
              for (final el in staff.measures[bar.index])
                _element(staff, el, xAt[el.start]!),
        ],
    ];

    final firstBar = bars.first.index;
    final endBar = bars.last.index + 1;
    return SystemLayout(
      firstBar: firstBar,
      endBar: endBar,
      top: top,
      height: height,
      staffTops: staffTops,
      headerX: headerX,
      musicX: musicX,
      right: barLines.isEmpty ? musicX : barLines.last,
      barLines: barLines,
      slots: slots,
      elements: elements,
      first: first,
      startQ: (firstBar * score.beatsPerBar).toDouble(),
      endQ: (endBar * score.beatsPerBar).toDouble(),
      nameBands: noteNames ? nameBands : null,
      fingerBands: fingered ? nameBands : null,
    );
  }

  ElementLayout _element(
    ScoreStaffEntity staff,
    ScoreElementEntity el,
    double x,
  ) {
    if (el.rest || el.notes.isEmpty) {
      return ElementLayout(element: el, x: x, heads: const [], stemUp: true);
    }
    final positions = [for (final n in el.notes) staff.position(n)];
    final lo = positions.reduce(math.min);
    final hi = positions.reduce(math.max);
    // The note farthest from the middle line decides the stem direction.
    final stemUp = (hi - 4) <= (4 - lo);

    // Seconds: the second head of a step goes on the other side of the stem.
    final order = [for (var i = 0; i < el.notes.length; i++) i]
      ..sort((a, b) => positions[a].compareTo(positions[b]));
    if (!stemUp) order.setAll(0, order.reversed.toList());
    final dx = List.filled(el.notes.length, 0.0);
    for (var k = 1; k < order.length; k++) {
      final i = order[k];
      final prev = order[k - 1];
      if ((positions[i] - positions[prev]).abs() == 1 && dx[prev] == 0) {
        dx[i] = (stemUp ? 1 : -1) * Spacing.headWidth * sp * 0.95;
      }
    }

    // Accidentals: top down, a new column when they would collide.
    final columns = List.filled(el.notes.length, 0);
    final lastInColumn = <int>[];
    final topDown = [for (var i = 0; i < el.notes.length; i++) i]
      ..sort((a, b) => positions[b].compareTo(positions[a]));
    for (final i in topDown) {
      if (el.notes[i].accidental.isEmpty) continue;
      var c = 0;
      while (c < lastInColumn.length && lastInColumn[c] - positions[i] < 6) {
        c++;
      }
      if (c == lastInColumn.length) {
        lastInColumn.add(positions[i]);
      } else {
        lastInColumn[c] = positions[i];
      }
      columns[i] = c;
    }

    return ElementLayout(
      element: el,
      x: x,
      stemUp: stemUp,
      heads: [
        for (var i = 0; i < el.notes.length; i++)
          HeadLayout(el.notes[i], positions[i], dx[i], columns[i]),
      ],
    );
  }

  void linkTies(List<SystemLayout> systems) {
    for (var s = 0; s < score.staves.length; s++) {
      ElementLayout? prev;
      SystemLayout? prevSystem;
      for (final system in systems) {
        for (final el in system.elements[s]) {
          if (prev != null && prev.heads.any((h) => h.note.tiesForward)) {
            if (prevSystem == system) {
              prev.tieToX = el.x;
            } else {
              prev.tieToX = prevSystem!.right;
              el.tieFromPreviousLine = true;
            }
          }
          prev = el;
          prevSystem = system;
        }
      }
    }
  }
}
