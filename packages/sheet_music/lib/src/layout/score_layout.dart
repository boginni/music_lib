import 'dart:math' as math;

import '../entities/clef_enum.dart';
import '../entities/score_entity.dart';
import '../entities/score_marker_entity.dart';
import '../entities/score_marker_kind_enum.dart';
import '../entities/score_trace_entity.dart';
import '../entities/score_trace_placement_enum.dart';
import 'records/cursor_slot_record.dart';
import 'records/onset_room_record.dart';
import 'records/staff_extent_record.dart';
import 'spacing_settings.dart';
import 'package:flutter/painting.dart' show Offset;

class ScoreLayout {
  ScoreLayout._(this.score, this.sp, this.width, this.systems);

  static ScoreLayout compute(
    ScoreEntity score,
    double width, {
    double sp = 8,
    bool noteNames = false,
    bool fingering = true,
    bool singleLine = false,
    int trailingBars = 0,
    bool fillWithBlankBars = false,
  }) {
    final metrics = _MetricsLayout(
      score,
      sp,
      noteNames: noteNames,
      fingering: fingering,
    );
    final bars = [
      for (var barIndex = 0; barIndex < score.bars; barIndex++)
        metrics.bar(barIndex),
      for (
        var barIndex = score.bars;
        barIndex < score.bars + trailingBars;
        barIndex++
      )
        metrics.blank(barIndex),
    ];

    final blank = metrics.blank(0).naturalWidth;

    double natural() => bars.fold(0.0, (w, b) => w + b.naturalWidth);

    if (singleLine && fillWithBlankBars) {
      final room = width - metrics.headerWidth(first: true) - sp - natural();

      for (var i = 0; i < (room / blank).floor(); i++) {
        bars.add(metrics.blank(bars.length));
      }
    }

    final lineWidth = singleLine
        ? metrics.headerWidth(first: true) + natural() + sp
        : width;

    final lines = <List<_BarLayout>>[];
    var line = <_BarLayout>[];
    var usedWidth = 0.0;

    double available() =>
        lineWidth - metrics.headerWidth(first: lines.isEmpty && line.isEmpty);

    for (final bar in bars) {
      if (line.isNotEmpty && usedWidth + bar.naturalWidth > available()) {
        lines.add(line);
        line = [];
        usedWidth = 0;
      }

      line.add(bar);
      usedWidth += bar.naturalWidth;
    }

    if (!singleLine && fillWithBlankBars) {
      var nextIndex = bars.length;

      while (line.isEmpty || usedWidth + blank <= available()) {
        line.add(metrics.blank(nextIndex++));
        usedWidth += blank;
      }
    }

    if (line.isNotEmpty || lines.isEmpty) lines.add(line);

    final systems = <SystemLayout>[];
    var top = 0.0;

    for (var i = 0; i < lines.length; i++) {
      final system = metrics.system(
        lines[i],
        width: lineWidth,
        first: i == 0,
        last: i == lines.length - 1,
        top: top,
      );

      systems.add(system);
      top += system.height;
    }

    metrics.linkTies(systems);

    return ScoreLayout._(score, sp, lineWidth, systems);
  }

  final ScoreEntity score;
  final double sp;
  final double width;
  final List<SystemLayout> systems;

  double get height => systems.isEmpty ? 0 : systems.last.bottom;

  double? markerX(int system, ScoreMarkerEntity marker) {
    final line = systems[system];
    final quarters = marker.quarters;

    if (quarters < line.startQ || quarters >= line.endQ) {
      return null;
    }

    final side = switch (marker.kind) {
      ScoreMarkerKindEnum.start => -1,
      ScoreMarkerKindEnum.end => 1,
    };

    return line.cursorX(quarters) + side * markerGap * sp;
  }

  List<List<Offset>> tracePaths(int system, ScoreTraceEntity trace) {
    final line = systems[system];

    final points = trace.points;

    if (points.isEmpty ||
        points.last.quarters < line.startQ ||
        points.first.quarters >= line.endQ) {
      return const [];
    }

    final staff = traceStaff(trace);

    if (staff == null) {
      return const [];
    }

    final clef = score.staves[staff].clef;

    final top = line.staffTops[staff] + 4 * sp;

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

      final nearestNote = pitch.round();
      final position =
          traceDiatonic(nearestNote, sharps: score.sharps) - clef.bottomLine;

      return top -
          position * sp / 2 -
          (pitch - nearestNote) * trace.semitone * sp;
    }

    final paths = <List<Offset>>[];
    var path = <Offset>[];

    for (final point in points) {
      final quarters = point.quarters;

      if (quarters < line.startQ || quarters >= line.endQ) {
        if (path.isNotEmpty) {
          paths.add(path);
          path = [];
        }

        continue;
      }

      path.add(
        Offset(line.cursorX(quarters), y(point.cents)),
      );
    }

    if (path.isNotEmpty) {
      paths.add(path);
    }

    return paths;
  }

  int? traceStaff(ScoreTraceEntity trace) {
    int? bestStaff;

    var bestDistance = double.infinity;

    for (var i = 0; i < score.staves.length; i++) {
      final staff = score.staves[i];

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

        bestStaff = i;
      }
    }

    return bestStaff;
  }

  static double tracePosition(int note) {
    const steps = <double>[0, 0.5, 1, 1.5, 2, 3, 3.5, 4, 4.5, 5, 5.5, 6];

    return (note ~/ 12 - 1) * 7 + steps[note % 12];
  }

  static int traceDiatonic(int note, {required int sharps}) {
    const bySharps = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
    const byFlats = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6];
    final step = (sharps >= 0 ? bySharps : byFlats)[note % 12];

    return (note ~/ 12 - 1) * 7 + step;
  }

  static const markerGap = 1.4;

  int systemAt(double quarters) {
    var lo = 0;

    var hi = systems.length - 1;

    var foundIndex = -1;

    while (lo <= hi) {
      final mid = (lo + hi) >> 1;

      if (systems[mid].startQ <= quarters) {
        foundIndex = mid;

        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }

    return foundIndex;
  }
}

class NameBandLayout {
  const NameBandLayout({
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

  final List<NameBandLayout?>? nameBands;

  final List<NameBandLayout?>? fingerBands;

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

  final List<CursorSlotRecord> slots;

  final List<List<ElementLayout>> elements;

  final bool first;

  final double startQ;
  final double endQ;

  double cursorX(double quarters) {
    if (slots.isEmpty) return musicX;

    var i = 0;

    while (i + 1 < slots.length && slots[i + 1].quarters <= quarters) {
      i++;
    }

    final slot = slots[i];

    final nextSlot = i + 1 < slots.length
        ? slots[i + 1]
        : CursorSlotRecord(quarters: endQ, x: right);
    final length = nextSlot.quarters - slot.quarters;

    if (quarters <= slot.quarters || length <= 0) return slot.x;

    return slot.x +
        (nextSlot.x - slot.x) *
            ((quarters - slot.quarters) / length).clamp(0, 1);
  }

  double? quartersNear(double x) {
    double? bestQuarters;

    var bestDx = double.infinity;

    for (final slot in slots) {
      final dx = (slot.x - x).abs();

      if (dx < bestDx) {
        bestDx = dx;

        bestQuarters = slot.quarters;
      }
    }

    return bestQuarters;
  }
}

class ElementLayout {
  const ElementLayout({
    required this.element,
    required this.x,
    required this.heads,
    required this.stemUp,
    this.tieToX,
    this.tieFromPreviousLine = false,
  });

  final ScoreElementEntity element;

  final double x;
  final List<HeadLayout> heads;
  final bool stemUp;

  final double? tieToX;

  final bool tieFromPreviousLine;

  ElementLayout tiedTo(double endX) => ElementLayout(
    element: element,
    x: x,
    heads: heads,
    stemUp: stemUp,
    tieToX: endX,
    tieFromPreviousLine: tieFromPreviousLine,
  );

  ElementLayout tiedFromPreviousLine() => ElementLayout(
    element: element,
    x: x,
    heads: heads,
    stemUp: stemUp,
    tieToX: tieToX,
    tieFromPreviousLine: true,
  );
}

class HeadLayout {
  const HeadLayout(this.note, this.position, this.dx, this.accidentalColumn);

  final ScoreNoteEntity note;

  final int position;

  final double dx;

  final int accidentalColumn;
}

class _BarLayout {
  _BarLayout(this.index, this.onsets, this.naturalWidth);

  final int index;

  final Map<double, OnsetRoomRecord> onsets;
  final double naturalWidth;
}

class _MetricsLayout {
  _MetricsLayout(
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
      (spacing.labelWidth +
          spacing.clef +
          score.sharps.abs() * spacing.keyAccidental +
          (first ? spacing.timeSignature : 0) +
          0.6);

  _BarLayout blank(int index) => _BarLayout(index, {
    0: OnsetRoomRecord(before: 0, after: spacing.after(4) * sp),
  }, _naturalWidth(spacing.after(4) * sp));

  double _naturalWidth(double content) =>
      (spacing.barPadStart + spacing.barPadEnd) * sp + content;

  _BarLayout bar(int index) {
    final onsets = <double, OnsetRoomRecord>{};

    for (final staff in score.staves) {
      if (index >= staff.measures.length) continue;

      for (final el in staff.measures[index]) {
        final spaceBefore = el.notes.any((n) => n.accidental.isNotEmpty)
            ? spacing.accidental * sp
            : 0.0;

        final spaceAfter =
            spacing.after(el.duration) * sp + (el.dots > 0 ? 0.6 * sp : 0);

        final room = onsets[el.offset];

        onsets[el.offset] = OnsetRoomRecord(
          before: math.max(room?.before ?? 0, spaceBefore),
          after: math.min(room?.after ?? double.infinity, spaceAfter),
        );
      }
    }

    if (onsets.isEmpty) {
      onsets[0] = OnsetRoomRecord(before: 0, after: spacing.after(4) * sp);
    }

    return _BarLayout(
      index,
      onsets,
      _naturalWidth(onsets.values.fold(0.0, (w, o) => w + o.before + o.after)),
    );
  }

  StaffExtentRecord _staffExtent(
    ScoreStaffEntity staff,
    List<_BarLayout> bars,
  ) {
    var hi = 8;

    var lo = 0;

    final named = noteNames && staff.clef != ClefEnum.percussion;

    var rows = 0;
    var fingeredRows = 0;

    for (final bar in bars) {
      if (bar.index >= staff.measures.length || bar.index >= score.bars) {
        continue;
      }

      for (final el in staff.measures[bar.index]) {
        rows = math.max(rows, el.notes.length);

        if (fingering) {
          fingeredRows = math.max(
            fingeredRows,
            el.notes.where((n) => n.fingering != null).length,
          );
        }

        for (final note in el.notes) {
          final position = staff.position(note);

          hi = math.max(hi, position);
          lo = math.min(lo, position);
        }
      }
    }

    final clear = (named && rows > 0) || fingeredRows > 0 ? 3.6 : 1.5;

    return StaffExtentRecord(
      above: sp * math.max(spacing.minAbove, (hi - 8) / 2 + clear),
      below: sp * math.max(spacing.minBelow, -lo / 2 + clear),
      names:
          (named ? sp * (rows * nameRow + 0.3) : 0.0) +
          (fingeredRows > 0 ? sp * (fingeredRows * fingerRow + 0.2) : 0.0),
      hasFingers: fingeredRows > 0,
    );
  }

  Set<int> get _namesBelow => {
    for (final group in score.groups)
      if (group.length > 1) group.last,
  };

  SystemLayout system(
    List<_BarLayout> bars, {
    required double width,
    required bool first,
    required bool last,
    required double top,
  }) {
    final staffTops = <double>[];

    final nameBands = <NameBandLayout?>[];

    var fingered = false;

    final namesBelow = _namesBelow;

    var y = 0.0;

    for (var i = 0; i < score.staves.length; i++) {
      final extent = _staffExtent(score.staves[i], bars);
      final above = extent.above;

      final below = extent.below;

      final names = extent.names;

      fingered = fingered || extent.hasFingers;

      final under = namesBelow.contains(i);
      final roomAbove = above + (under ? 0 : names);

      y += i == 0 ? roomAbove : roomAbove + spacing.staffGap * sp;
      staffTops.add(y);

      final bottomLine = y + 4 * sp;

      nameBands.add(
        names == 0
            ? null
            : under
            ? NameBandLayout(
                top: bottomLine + below,
                bottom: bottomLine + below + names,
                below: true,
              )
            : NameBandLayout(
                top: y - above - names,
                bottom: y - above,
                below: false,
              ),
      );

      y = bottomLine + below + (under ? names : 0);
    }

    final height = y + spacing.systemGap * sp;

    final headerX = spacing.labelWidth * sp;
    final musicX = headerWidth(first: first);
    final natural = bars.fold(0.0, (w, b) => w + b.naturalWidth);
    final stretchable = bars.fold(
      0.0,
      (w, b) => w + b.onsets.values.fold(0.0, (s, o) => s + o.after),
    );

    final spare = width - musicX - natural;
    final stretch = stretchable == 0 || (last && spare > 0.3 * (width - musicX))
        ? 1.0
        : math.max(0.5, 1 + spare / stretchable);

    final slots = <CursorSlotRecord>[];
    final barLines = <double>[];
    var x = musicX;

    for (final bar in bars) {
      x += spacing.barPadStart * sp;

      final offsets = bar.onsets.keys.toList()..sort();

      for (final offset in offsets) {
        final room = bar.onsets[offset]!;

        x += room.before;
        slots.add(
          CursorSlotRecord(
            quarters: bar.index * score.beatsPerBar + offset,
            x: x + sp * 0.65,
          ),
        );

        x += room.after * stretch;
      }

      x += spacing.barPadEnd * sp;
      barLines.add(x);
    }

    final xAt = {for (final slot in slots) slot.quarters: slot.x};

    final elements = [
      for (final staff in score.staves)
        [
          for (final bar in bars)
            if (bar.index < staff.measures.length && bar.index < score.bars)
              for (final el in staff.measures[bar.index])
                _layOutElement(staff, el, xAt[el.start]!),
        ],
    ];

    final firstBar = bars.firstOrNull?.index ?? 0;
    final endBar = bars.isEmpty ? 0 : bars.last.index + 1;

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

  ElementLayout _layOutElement(
    ScoreStaffEntity staff,
    ScoreElementEntity el,
    double x,
  ) {
    if (el.rest || el.notes.isEmpty) {
      return ElementLayout(element: el, x: x, heads: const [], stemUp: true);
    }

    final positions = [for (final note in el.notes) staff.position(note)];
    final lo = positions.reduce(math.min);

    final hi = positions.reduce(math.max);

    final stemUp = (hi - 4) <= (4 - lo);

    final order = [for (var i = 0; i < el.notes.length; i++) i]
      ..sort((a, b) => positions[a].compareTo(positions[b]));

    if (!stemUp) order.setAll(0, order.reversed.toList());

    final dx = List.filled(el.notes.length, 0.0);

    for (var orderIndex = 1; orderIndex < order.length; orderIndex++) {
      final i = order[orderIndex];
      final prev = order[orderIndex - 1];

      if ((positions[i] - positions[prev]).abs() == 1 && dx[prev] == 0) {
        dx[i] = (stemUp ? 1 : -1) * spacing.headWidth * sp * 0.95;
      }
    }

    final columns = List.filled(el.notes.length, 0);
    final lastInColumn = <int>[];
    final topDown = [for (var i = 0; i < el.notes.length; i++) i]
      ..sort((a, b) => positions[b].compareTo(positions[a]));

    for (final i in topDown) {
      if (el.notes[i].accidental.isEmpty) continue;

      var column = 0;

      while (column < lastInColumn.length &&
          lastInColumn[column] - positions[i] < 6) {
        column++;
      }

      if (column == lastInColumn.length) {
        lastInColumn.add(positions[i]);
      } else {
        lastInColumn[column] = positions[i];
      }

      columns[i] = column;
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
    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      List<ElementLayout>? previousLine;
      double previousRight = 0;
      var previousIndex = 0;

      for (final system in systems) {
        final elements = system.elements[staffIndex];

        for (var i = 0; i < elements.length; i++) {
          if (previousLine != null &&
              previousLine[previousIndex].heads.any(
                (head) => head.note.tiesForward,
              )) {
            final isSameLine = identical(previousLine, elements);

            previousLine[previousIndex] = previousLine[previousIndex].tiedTo(
              isSameLine ? elements[i].x : previousRight,
            );

            if (!isSameLine) {
              elements[i] = elements[i].tiedFromPreviousLine();
            }
          }

          previousLine = elements;
          previousRight = system.right;
          previousIndex = i;
        }
      }
    }
  }
}
