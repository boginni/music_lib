import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../entities/score_entity.dart';
import '../../entities/score_colors.dart';
import '../../layout/score_layout.dart';
import '../../layout/spacing_settings.dart';
import 'engraving.dart';
import 'glyph_painter.dart';
import 'smufl_glyph_enum.dart';
import 'tie_shape.dart';
import 'records/flag_glyph_record.dart';
import 'records/staff_side_record.dart';
import 'system_header_painter.dart';

String noteName(List<String> names, ScoreNoteEntity note) {
  final sign = switch (note.alter) {
    1 => '♯',
    2 => '♯♯',
    -1 => '♭',
    -2 => '♭♭',
    _ => '',
  };

  return '${names[note.step]}$sign';
}

class SystemPainter extends CustomPainter {
  SystemPainter(
    this.layout,
    this.system, {
    required this.colors,
    this.noteNames,
  });

  final ScoreLayout layout;
  final SystemLayout system;
  final ScoreColors colors;

  final List<String>? noteNames;
  late final _glyphs = GlyphPainter(layout.sp);
  late final _header = SystemHeaderPainter(
    layout,
    system,
    _glyphs,
    colors: colors,
  );

  Color get ink => colors.ink;

  ScoreEntity get score => layout.score;
  double get sp => layout.sp;

  double staffY(int staff, num position) =>
      system.staffTops[staff] + (8 - position) * sp / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = colors.lines
      ..strokeWidth = math.max(1, sp * engraving.staffLine);

    final thick = Paint()
      ..color = ink
      ..strokeWidth = math.max(1.5, sp * 0.16);

    _header.paintLabels(canvas);

    _noteNames(canvas);

    _paintFingerings(canvas);

    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      final top = system.staffTops[staffIndex];

      for (var lineIndex = 0; lineIndex < 5; lineIndex++) {
        final y = top + lineIndex * sp;

        canvas.drawLine(
          Offset(system.headerX, y),
          Offset(system.right, y),
          line,
        );
      }

      _header.paintStaffHeader(canvas, staffIndex);

      for (final x in system.barLines) {
        canvas.drawLine(Offset(x, top), Offset(x, top + 4 * sp), line);
      }
    }

    final topY = system.staffTops.first;
    final bottomY = system.staffTops.last + 4 * sp;

    canvas.drawLine(
      Offset(system.headerX, topY),
      Offset(system.headerX, bottomY),
      thick,
    );

    for (final group in score.groups.where((g) => g.length > 1)) {
      final gTop = system.staffTops[group.first];
      final gBottom = system.staffTops[group.last] + 4 * sp;

      for (final x in system.barLines) {
        canvas.drawLine(Offset(x, gTop), Offset(x, gBottom), line);
      }

      _header.paintBrace(canvas, system.headerX - sp * 0.4, gTop, gBottom);
    }

    _header.paintBarNumber(canvas);

    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      final staff = score.staves[staffIndex];

      for (
        var barIndex = system.firstBar;
        barIndex < math.min(system.endBar, score.bars);
        barIndex++
      ) {
        if (barIndex >= staff.measures.length ||
            staff.measures[barIndex].isEmpty) {
          _wholeBarRest(canvas, staffIndex, barIndex);
        }
      }

      for (final el in system.elements[staffIndex]) {
        if (el.element.rest || el.heads.isEmpty) {
          _paintRest(canvas, staffIndex, el);
        } else {
          drawNote(canvas, staffIndex, el, ink);
        }
      }
    }
  }

  void _noteNames(Canvas canvas) {
    if (noteNames == null || system.nameBands == null) {
      return;
    }

    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      for (final el in system.elements[staffIndex]) {
        drawNoteNames(canvas, staffIndex, el);
      }
    }
  }

  void drawNoteNames(
    Canvas canvas,
    int staffIndex,
    ElementLayout el, {
    Color? color,
    double scale = 1,
  }) {
    final names = noteNames;

    final bands = system.nameBands;

    if (names == null || names.length != 7 || bands == null) {
      return;
    }

    final band = bands[staffIndex];

    final notes = [...el.element.notes]
      ..sort((a, b) => b.diatonic.compareTo(a.diatonic));

    if (band == null || notes.isEmpty || el.heads.isEmpty) {
      return;
    }

    final row = sp * 1.25;
    final style = TextStyle(
      color: color ?? colors.part(score.staves[staffIndex].part),
      fontFamily: colors.fontFamily,
      fontSize: sp * 1.05 * scale,
      height: 1,
      fontWeight: FontWeight.w600,
    );

    final fingers = _mostFingers(staffIndex) * _fingerRow;
    double y;

    if (band.below) {
      y = _alignedEdge(staffIndex, el, below: true) + fingers;
    } else {
      y =
          _alignedEdge(staffIndex, el, below: false) -
          fingers -
          notes.length * row;
    }

    for (final note in notes) {
      final tp = TextPainter(
        text: TextSpan(
          text: noteName(names, note),
          style: note.tiedFromBefore && color == null
              ? style.copyWith(color: style.color?.withValues(alpha: 0.4))
              : style,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(
        canvas,
        Offset(el.x - tp.width / 2, y + (row - tp.height) / 2),
      );

      y += row;
    }
  }

  double get _fingerRow => sp * 1.05;

  int _fingerRows(ScoreElementEntity el) =>
      el.notes.where((n) => n.fingering != null).length;

  final _mostFingersCache = <int, int>{};

  int _mostFingers(int staffIndex) => system.fingerBands?[staffIndex] == null
      ? 0
      : _mostFingersCache[staffIndex] ??= system.elements[staffIndex].fold(
          0,
          (most, el) => math.max(most, _fingerRows(el.element)),
        );

  double get _alignReach => sp * 4.5;

  final _alignedCache = <StaffSideRecord, double>{};

  double _alignedEdge(int staffIndex, ElementLayout el, {required bool below}) {
    final ownEdge = _outerEdge(staffIndex, el, below: below);

    final top = system.staffTops[staffIndex];
    final base = below ? top + sp * 4.6 : top - sp * 0.6;

    bool near(double edge) => (edge - base).abs() <= _alignReach;

    if (!near(ownEdge)) {
      return ownEdge;
    }

    return _alignedCache[StaffSideRecord(
      staff: staffIndex,
      isBelow: below,
    )] ??= [
      for (final otherElement in system.elements[staffIndex])
        if (otherElement.heads.isNotEmpty)
          _outerEdge(staffIndex, otherElement, below: below),
    ].where(near).fold(base, (b, e) => below ? math.max(b, e) : math.min(b, e));
  }

  double _outerEdge(int staffIndex, ElementLayout el, {required bool below}) {
    final top = system.staffTops[staffIndex];

    final positions = el.heads.map((h) => h.position);

    if (below) {
      final low = staffY(staffIndex, positions.reduce(math.min));

      return math.max(low + sp * (el.stemUp ? 1.0 : 3.8), top + sp * 4.6);
    }

    final high = staffY(staffIndex, positions.reduce(math.max));

    return math.min(high - sp * (el.stemUp ? 3.8 : 1.0), top - sp * 0.6);
  }

  void _paintFingerings(Canvas canvas) {
    final bands = system.fingerBands;

    if (bands == null) {
      return;
    }

    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      final band = bands[staffIndex];

      if (band == null) {
        continue;
      }

      for (final el in system.elements[staffIndex]) {
        final notes = [
          for (final note in el.element.notes)
            if (note.fingering != null) note,
        ]..sort((a, b) => b.diatonic.compareTo(a.diatonic));

        if (notes.isEmpty || el.heads.isEmpty) {
          continue;
        }

        final row = _fingerRow;

        final style = TextStyle(
          color: ink,
          fontFamily: colors.fontFamily,
          fontSize: sp * 1.1,
          height: 1,
          fontWeight: FontWeight.w700,
        );

        var y = band.below
            ? _alignedEdge(staffIndex, el, below: true)
            : _alignedEdge(staffIndex, el, below: false) - notes.length * row;

        for (final note in notes) {
          final tp = TextPainter(
            text: TextSpan(text: note.fingering, style: style),
            textDirection: TextDirection.ltr,
          )..layout();

          tp.paint(
            canvas,
            Offset(el.x - tp.width / 2, y + (row - tp.height) / 2),
          );

          y += row;
        }
      }
    }
  }

  void paintLabels(Canvas canvas) => _header.paintLabels(canvas);

  void _wholeBarRest(Canvas canvas, int staffIndex, int bar) {
    final i = bar - system.firstBar;
    final start = i == 0 ? system.musicX : system.barLines[i - 1];
    final cx = (start + system.barLines[i]) / 2;

    _glyphs.paintCentered(
      canvas,
      SmuflGlyphEnum.restWhole,
      Offset(cx, staffY(staffIndex, 6)),
      ink,
    );
  }

  void _paintRest(Canvas canvas, int staffIndex, ElementLayout el) {
    final element = el.element;
    final fullBar =
        element.offset == 0 && element.duration >= score.beatsPerBar;

    if (fullBar || element.type == 'whole') {
      final bar = (element.start / score.beatsPerBar).floor();

      _wholeBarRest(canvas, staffIndex, bar);

      return;
    }

    final glyph = switch (element.type) {
      'half' => SmuflGlyphEnum.restHalf,
      'quarter' => SmuflGlyphEnum.restQuarter,
      'eighth' => SmuflGlyphEnum.rest8th,
      '16th' => SmuflGlyphEnum.rest16th,
      _ => SmuflGlyphEnum.rest32nd,
    };

    _glyphs.paintCentered(
      canvas,
      glyph,
      Offset(el.x, staffY(staffIndex, 4)),
      ink,
    );

    _paintDots(canvas, staffIndex, el, el.x + sp, 5, ink);
  }

  void _paintDots(
    Canvas canvas,
    int staffIndex,
    ElementLayout el,
    double x,
    int position,
    Color color,
  ) {
    final dotPosition = position.isEven ? position + 1 : position;

    for (var dotIndex = 0; dotIndex < el.element.dots; dotIndex++) {
      canvas.drawCircle(
        Offset(x + dotIndex * sp * 0.6, staffY(staffIndex, dotPosition)),
        sp * 0.17,
        Paint()..color = color,
      );
    }
  }

  void drawNote(Canvas canvas, int staffIndex, ElementLayout el, Color color) {
    final element = el.element;

    final hw = spacing.headWidth * sp;

    final head = switch (element.type) {
      'whole' => SmuflGlyphEnum.noteheadWhole,
      'half' => SmuflGlyphEnum.noteheadHalf,
      _ => SmuflGlyphEnum.noteheadBlack,
    };

    final positions = el.heads.map((h) => h.position);
    final hi = positions.reduce(math.max);

    final lo = positions.reduce(math.min);

    final reach = (head.width / 2 + engraving.legerExtension) * sp;

    final legerLeft = el.x + el.heads.fold(0.0, (m, h) => math.min(m, h.dx));

    final legerRight = el.x + el.heads.fold(0.0, (m, h) => math.max(m, h.dx));
    final leger = Paint()
      ..color = color
      ..strokeWidth = math.max(1, sp * engraving.legerLine);

    for (final position in [
      for (var position = 10; position <= hi; position += 2) position,
      for (var position = -2; position >= lo; position -= 2) position,
    ]) {
      final y = staffY(staffIndex, position);

      canvas.drawLine(
        Offset(legerLeft - reach, y),
        Offset(legerRight + reach, y),
        leger,
      );
    }

    for (final noteHead in el.heads) {
      final center = Offset(
        el.x + noteHead.dx,
        staffY(staffIndex, noteHead.position),
      );

      _glyphs.paintCentered(
        canvas,
        noteHead.note.cross ? SmuflGlyphEnum.noteheadXBlack : head,
        center,
        color,
      );

      if (noteHead.note.accidental.isNotEmpty) {
        final shift = el.heads.any((o) => o.dx < 0) ? -hw : 0;

        _glyphs.paintAccidental(
          canvas,
          noteHead.note.accidental,
          el.x - hw * 0.6 + shift - noteHead.accidentalColumn * sp * 1.1,
          center.dy,
          color,
          alignRight: true,
        );
      }

      _paintTies(canvas, staffIndex, el, noteHead, center, color);
    }

    if (element.type != 'whole') {
      final flags = switch (element.type) {
        'eighth' => 1,
        '16th' => 2,
        '32nd' => 3,
        _ => 0,
      };

      final up = el.stemUp ? -1.0 : 1.0;
      final thickness = math.max(1.0, sp * engraving.stem);
      final edge = el.stemUp
          ? el.x + head.width / 2 * sp - thickness
          : el.x - head.width / 2 * sp;
      final sx = edge + thickness / 2;
      final fromY =
          staffY(staffIndex, el.stemUp ? lo : hi) -
          up * engraving.stemAttach * sp;

      var toY =
          staffY(staffIndex, el.stemUp ? hi : lo) + up * spacing.stem * sp;
      final mid = staffY(staffIndex, 4);

      toY = el.stemUp ? math.min(toY, mid) : math.max(toY, mid);

      if (flags == 3) {
        toY += up * sp * 0.75;
      }

      canvas.drawLine(
        Offset(sx, fromY),
        Offset(sx, toY),
        Paint()
          ..color = color
          ..strokeWidth = thickness,
      );

      if (flags > 0) {
        final flag = (el.stemUp ? _flagsUp : _flagsDown)[flags]!;

        _glyphs.paint(
          canvas,
          flag.glyph,
          Offset(edge, toY + flag.anchor * sp),
          color,
        );
      }
    }

    final rightmost = el.heads.fold(0.0, (m, h) => math.max(m, h.dx));

    for (final noteHead in el.heads) {
      _paintDots(
        canvas,
        staffIndex,
        el,
        el.x + rightmost + hw * 0.5 + sp * 0.45,
        noteHead.position,
        color,
      );
    }
  }

  /// Each flag with the height of its stemUpNW / stemDownSW anchor.
  static const _flagsUp = {
    1: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag8thUp, anchor: -0.04),
    2: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag16thUp, anchor: -0.088),
    3: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag32ndUp, anchor: 0.376),
  };

  static const _flagsDown = {
    1: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag8thDown, anchor: 0.132),
    2: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag16thDown, anchor: 0.128),
    3: FlagGlyphRecord(glyph: SmuflGlyphEnum.flag32ndDown, anchor: -0.448),
  };

  void _paintTies(
    Canvas canvas,
    int staffIndex,
    ElementLayout el,
    HeadLayout noteHead,
    Offset center,
    Color color,
  ) {
    final hw = spacing.headWidth * sp;

    final dir = el.stemUp ? 1.0 : -1.0;

    void arc(double x0, double x1) {
      if (x1 - x0 < sp * 0.5) return;
      paintTie(
        canvas,
        x0: x0,
        x1: x1,
        y: center.dy + dir * sp * 0.55,
        bend: dir * math.min(sp * 1.2, (x1 - x0) * 0.18 + sp * 0.3),
        sp: sp,
        color: color,
      );
    }

    if (noteHead.note.tiesForward && el.tieToX != null) {
      arc(center.dx + hw * 0.4, el.tieToX! - hw * 0.5);
    }

    if (el.tieFromPreviousLine && noteHead.note.tiedFromBefore) {
      arc(system.musicX - sp * 0.3, center.dx - hw * 0.5);
    }
  }

  @override
  bool shouldRepaint(SystemPainter old) =>
      old.system != system ||
      old.layout != layout ||
      old.colors != colors ||
      !listEquals(old.noteNames, noteNames);
}
