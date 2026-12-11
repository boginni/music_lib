import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../entities/score_entity.dart';
import '../../entities/clef_enum.dart';
import '../../entities/score_colors.dart';
import '../../layout/score_layout.dart';
import 'engraving.dart';
import 'glyph_painter.dart';
import 'smufl_glyph_enum.dart';
import 'tie_shape.dart';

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
  }) : _glyphs = GlyphPainter(layout.sp);

  final ScoreLayout layout;
  final SystemLayout system;
  final ScoreColors colors;

  final List<String>? noteNames;
  final GlyphPainter _glyphs;

  Color get ink => colors.ink;

  ScoreEntity get score => layout.score;
  double get sp => layout.sp;

  double staffY(int staff, num position) =>
      system.staffTops[staff] + (8 - position) * sp / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = colors.lines
      ..strokeWidth = math.max(1, sp * Engraving.staffLine);
    final thick = Paint()
      ..color = ink
      ..strokeWidth = math.max(1.5, sp * 0.16);

    _labels(canvas);
    _noteNames(canvas);
    _fingerings(canvas);
    for (var s = 0; s < score.staves.length; s++) {
      final top = system.staffTops[s];
      for (var l = 0; l < 5; l++) {
        final y = top + l * sp;
        canvas.drawLine(
          Offset(system.headerX, y),
          Offset(system.right, y),
          line,
        );
      }
      _header(canvas, s);
      for (final x in system.barLines) {
        canvas.drawLine(Offset(x, top), Offset(x, top + 4 * sp), line);
      }
    }

    final first = system.staffTops.first;
    final last = system.staffTops.last + 4 * sp;
    canvas.drawLine(
      Offset(system.headerX, first),
      Offset(system.headerX, last),
      thick,
    );
    for (final group in score.groups.where((g) => g.length > 1)) {
      final gTop = system.staffTops[group.first];
      final gBottom = system.staffTops[group.last] + 4 * sp;
      for (final x in system.barLines) {
        canvas.drawLine(Offset(x, gTop), Offset(x, gBottom), line);
      }
      _brace(canvas, system.headerX - sp * 0.4, gTop, gBottom);
    }
    _barNumber(canvas);

    for (var s = 0; s < score.staves.length; s++) {
      final staff = score.staves[s];
      for (
        var b = system.firstBar;
        b < math.min(system.endBar, score.bars);
        b++
      ) {
        if (b >= staff.measures.length || staff.measures[b].isEmpty) {
          _wholeBarRest(canvas, s, b);
        }
      }
      for (final el in system.elements[s]) {
        if (el.element.rest || el.heads.isEmpty) {
          _rest(canvas, s, el);
        } else {
          drawNote(canvas, s, el, ink);
        }
      }
    }
  }

  void _noteNames(Canvas canvas) {
    if (noteNames == null || system.nameBands == null) {
      return;
    }
    for (var s = 0; s < score.staves.length; s++) {
      for (final el in system.elements[s]) {
        drawNoteNames(canvas, s, el);
      }
    }
  }

  void drawNoteNames(
    Canvas canvas,
    int s,
    ElementLayout el, {
    Color? color,
    double scale = 1,
  }) {
    final names = noteNames;
    final bands = system.nameBands;
    if (names == null || names.length != 7 || bands == null) {
      return;
    }
    final band = bands[s];
    final notes = [...el.element.notes]
      ..sort((a, b) => b.diatonic.compareTo(a.diatonic));
    if (band == null || notes.isEmpty || el.heads.isEmpty) {
      return;
    }
    final row = sp * 1.25;
    final style = TextStyle(
      color: color ?? colors.part(score.staves[s].part),
      fontFamily: colors.fontFamily,
      fontSize: sp * 1.05 * scale,
      height: 1,
      fontWeight: FontWeight.w600,
    );

    final fingers = _mostFingers(s) * _fingerRow;
    double y;
    if (band.below) {
      y = _edge(s, el, below: true) + fingers;
    } else {
      y = _edge(s, el, below: false) - fingers - notes.length * row;
    }
    for (final n in notes) {
      final tp = TextPainter(
        text: TextSpan(
          text: noteName(names, n),
          style: n.tiedFromBefore && color == null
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

  int _mostFingers(int s) => system.fingerBands?[s] == null
      ? 0
      : _mostFingersCache[s] ??= system.elements[s].fold(
          0,
          (most, el) => math.max(most, _fingerRows(el.element)),
        );

  double get _alignReach => sp * 4.5;

  final _alignedCache = <(int, bool), double>{};

  double _edge(int s, ElementLayout el, {required bool below}) {
    final own = _outside(s, el, below: below);
    final top = system.staffTops[s];
    final base = below ? top + sp * 4.6 : top - sp * 0.6;
    bool near(double edge) => (edge - base).abs() <= _alignReach;
    if (!near(own)) {
      return own;
    }
    return _alignedCache[(s, below)] ??= [
      for (final other in system.elements[s])
        if (other.heads.isNotEmpty) _outside(s, other, below: below),
    ].where(near).fold(base, (b, e) => below ? math.max(b, e) : math.min(b, e));
  }

  double _outside(int s, ElementLayout el, {required bool below}) {
    final top = system.staffTops[s];
    final positions = el.heads.map((h) => h.position);
    if (below) {
      final low = staffY(s, positions.reduce(math.min));
      return math.max(low + sp * (el.stemUp ? 1.0 : 3.8), top + sp * 4.6);
    }
    final high = staffY(s, positions.reduce(math.max));
    return math.min(high - sp * (el.stemUp ? 3.8 : 1.0), top - sp * 0.6);
  }

  void _fingerings(Canvas canvas) {
    final bands = system.fingerBands;
    if (bands == null) {
      return;
    }
    for (var s = 0; s < score.staves.length; s++) {
      final band = bands[s];
      if (band == null) {
        continue;
      }
      for (final el in system.elements[s]) {
        final notes = [
          for (final n in el.element.notes)
            if (n.fingering != null) n,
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
            ? _edge(s, el, below: true)
            : _edge(s, el, below: false) - notes.length * row;
        for (final n in notes) {
          final tp = TextPainter(
            text: TextSpan(text: n.fingering, style: style),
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

  void paintLabels(Canvas canvas) => _labels(canvas);

  void _labels(Canvas canvas) {
    void label(int staff, String text, double centerY) {
      final style = TextStyle(
        color: colors.part(score.staves[staff].part),
        fontFamily: colors.fontFamily,
        fontSize: sp * 1.35,
        fontWeight: FontWeight.w600,
      );
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: system.headerX - sp * 1.2);
      tp.paint(
        canvas,
        Offset(system.headerX - sp * 1.2 - tp.width, centerY - tp.height / 2),
      );
    }

    final labelled = <int>{};
    for (final group in score.groups) {
      final staff = score.staves[group.first];
      final top = system.staffTops[group.first];
      final bottom = system.staffTops[group.last] + 4 * sp;

      final text = group.length > 1
          ? staff.abbreviation.replaceAll(RegExp(r'\s*RH$'), '')
          : staff.abbreviation;
      label(group.first, text, (top + bottom) / 2);
      labelled.addAll(group);
    }
    for (var s = 0; s < score.staves.length; s++) {
      if (!labelled.contains(s)) {
        label(s, score.staves[s].abbreviation, system.staffTops[s] + 2 * sp);
      }
    }
  }

  void _brace(Canvas canvas, double x, double top, double bottom) {
    const brace = SmuflGlyphEnum.brace;
    final scale = (bottom - top) / (brace.top * sp);
    _glyphs.paint(
      canvas,
      brace,
      Offset(x - brace.right * scale * sp, bottom),
      ink,
      scale: scale,
    );
  }

  void _barNumber(Canvas canvas) {
    final tp = TextPainter(
      text: TextSpan(
        text: '${system.firstBar + 1}',
        style: TextStyle(
          color: ink.withValues(alpha: 0.6),
          fontSize: sp * 1.1,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(system.headerX, system.staffTops.first - sp * 0.6 - tp.height),
    );
  }

  void _header(Canvas canvas, int s) {
    final staff = score.staves[s];
    final treble = staff.clef == ClefEnum.treble;
    final percussion = staff.clef == ClefEnum.percussion;
    var x = system.headerX + sp * 0.5;
    if (percussion) {
      final bar = Paint()
        ..color = ink
        ..strokeWidth = sp * 0.45;
      for (final dx in [sp * 0.6, sp * 1.5]) {
        canvas.drawLine(
          Offset(x + dx, staffY(s, 6)),
          Offset(x + dx, staffY(s, 2)),
          bar,
        );
      }
    } else if (treble) {
      _glyphs.paint(canvas, SmuflGlyphEnum.gClef, Offset(x, staffY(s, 2)), ink);
    } else if (staff.clef == ClefEnum.alto) {
      _glyphs.paint(canvas, SmuflGlyphEnum.cClef, Offset(x, staffY(s, 4)), ink);
    } else {
      _glyphs.paint(canvas, SmuflGlyphEnum.fClef, Offset(x, staffY(s, 6)), ink);
      if (staff.clef == ClefEnum.bass8vb) {
        _glyphs.paintCentered(
          canvas,
          SmuflGlyphEnum.clef8,
          Offset(x + SmuflGlyphEnum.fClef.width * sp / 2, staffY(s, -1.5)),
          ink,
        );
      }
    }
    x += Spacing.clef * sp;

    const sharpPos = [8, 5, 9, 6, 3, 7, 4];
    const flatPos = [4, 7, 3, 6, 2, 5, 1];
    final shift = switch (staff.clef) {
      ClefEnum.treble || ClefEnum.percussion => 0,
      ClefEnum.alto => -1,
      ClefEnum.bass || ClefEnum.bass8vb => -2,
    };
    final n = percussion ? 0 : score.sharps.abs();
    for (var i = 0; i < n; i++) {
      final p = (score.sharps > 0 ? sharpPos : flatPos)[i] + shift;
      _accidental(canvas, score.sharps > 0 ? '#' : 'b', x, staffY(s, p), ink);
      x += Spacing.keyAccidental * sp;
    }

    if (system.first) {
      final cx = x + sp * 1.1;
      _timeSignature(canvas, '${score.beatsPerBar}', cx, staffY(s, 6));
      _timeSignature(canvas, '4', cx, staffY(s, 2));
    }
  }

  void _timeSignature(Canvas canvas, String digits, double cx, double y) {
    final glyphs = [
      for (final d in digits.codeUnits) SmuflGlyphEnum.timeSig(d - 0x30),
    ];
    var x = cx - glyphs.fold(0.0, (w, g) => w + g.width) * sp / 2;
    for (final g in glyphs) {
      _glyphs.paint(canvas, g, Offset(x - g.left * sp, y), ink);
      x += g.width * sp;
    }
  }

  void _accidental(
    Canvas canvas,
    String sign,
    double x,
    double y,
    Color color, {
    bool alignRight = false,
  }) {
    final glyph = switch (sign) {
      '#' => SmuflGlyphEnum.accidentalSharp,
      'b' => SmuflGlyphEnum.accidentalFlat,
      'n' => SmuflGlyphEnum.accidentalNatural,
      '##' => SmuflGlyphEnum.accidentalDoubleSharp,
      'bb' => SmuflGlyphEnum.accidentalDoubleFlat,
      _ => null,
    };
    if (glyph == null) {
      return;
    }
    final left = alignRight ? x - glyph.right * sp : x - glyph.left * sp;
    _glyphs.paint(canvas, glyph, Offset(left, y), color);
  }

  void _wholeBarRest(Canvas canvas, int s, int bar) {
    final i = bar - system.firstBar;
    final start = i == 0 ? system.musicX : system.barLines[i - 1];
    final cx = (start + system.barLines[i]) / 2;
    _glyphs.paintCentered(
      canvas,
      SmuflGlyphEnum.restWhole,
      Offset(cx, staffY(s, 6)),
      ink,
    );
  }

  void _rest(Canvas canvas, int s, ElementLayout el) {
    final e = el.element;
    final fullBar = e.offset == 0 && e.duration >= score.beatsPerBar;
    if (fullBar || e.type == 'whole') {
      final bar = (e.start / score.beatsPerBar).floor();
      _wholeBarRest(canvas, s, bar);
      return;
    }
    final glyph = switch (e.type) {
      'half' => SmuflGlyphEnum.restHalf,
      'quarter' => SmuflGlyphEnum.restQuarter,
      'eighth' => SmuflGlyphEnum.rest8th,
      '16th' => SmuflGlyphEnum.rest16th,
      _ => SmuflGlyphEnum.rest32nd,
    };
    _glyphs.paintCentered(canvas, glyph, Offset(el.x, staffY(s, 4)), ink);
    _dots(canvas, s, el, el.x + sp, 5, ink);
  }

  void _dots(
    Canvas canvas,
    int s,
    ElementLayout el,
    double x,
    int position,
    Color color,
  ) {
    final p = position.isEven ? position + 1 : position;
    for (var d = 0; d < el.element.dots; d++) {
      canvas.drawCircle(
        Offset(x + d * sp * 0.6, staffY(s, p)),
        sp * 0.17,
        Paint()..color = color,
      );
    }
  }

  void drawNote(Canvas canvas, int s, ElementLayout el, Color color) {
    final e = el.element;
    final hw = Spacing.headWidth * sp;
    final head = switch (e.type) {
      'whole' => SmuflGlyphEnum.noteheadWhole,
      'half' => SmuflGlyphEnum.noteheadHalf,
      _ => SmuflGlyphEnum.noteheadBlack,
    };

    final positions = el.heads.map((h) => h.position);
    final hi = positions.reduce(math.max);
    final lo = positions.reduce(math.min);
    final reach = (head.width / 2 + Engraving.legerExtension) * sp;
    final legerLeft = el.x + el.heads.fold(0.0, (m, h) => math.min(m, h.dx));
    final legerRight = el.x + el.heads.fold(0.0, (m, h) => math.max(m, h.dx));
    final leger = Paint()
      ..color = color
      ..strokeWidth = math.max(1, sp * Engraving.legerLine);
    for (final p in [
      for (var p = 10; p <= hi; p += 2) p,
      for (var p = -2; p >= lo; p -= 2) p,
    ]) {
      final y = staffY(s, p);
      canvas.drawLine(
        Offset(legerLeft - reach, y),
        Offset(legerRight + reach, y),
        leger,
      );
    }

    for (final h in el.heads) {
      final c = Offset(el.x + h.dx, staffY(s, h.position));
      _glyphs.paintCentered(
        canvas,
        h.note.cross ? SmuflGlyphEnum.noteheadXBlack : head,
        c,
        color,
      );
      if (h.note.accidental.isNotEmpty) {
        final left = el.heads.any((o) => o.dx < 0) ? -hw : 0;
        _accidental(
          canvas,
          h.note.accidental,
          el.x - hw * 0.6 + left - h.accidentalColumn * sp * 1.1,
          c.dy,
          color,
          alignRight: true,
        );
      }
      _ties(canvas, s, el, h, c, color);
    }

    if (e.type != 'whole') {
      final flags = switch (e.type) {
        'eighth' => 1,
        '16th' => 2,
        '32nd' => 3,
        _ => 0,
      };
      final up = el.stemUp ? -1.0 : 1.0;
      final thickness = math.max(1.0, sp * Engraving.stem);
      final edge = el.stemUp
          ? el.x + head.width / 2 * sp - thickness
          : el.x - head.width / 2 * sp;
      final sx = edge + thickness / 2;
      final fromY =
          staffY(s, el.stemUp ? lo : hi) - up * Engraving.stemAttach * sp;
      var toY = staffY(s, el.stemUp ? hi : lo) + up * Spacing.stem * sp;
      final mid = staffY(s, 4);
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
        final (flag, anchor) = _flags[(flags, el.stemUp)]!;
        _glyphs.paint(canvas, flag, Offset(edge, toY + anchor * sp), color);
      }
    }

    final rightmost = el.heads.fold(0.0, (m, h) => math.max(m, h.dx));
    for (final h in el.heads) {
      _dots(
        canvas,
        s,
        el,
        el.x + rightmost + hw * 0.5 + sp * 0.45,
        h.position,
        color,
      );
    }
  }

  // Each flag with the height of its stemUpNW / stemDownSW anchor.
  static const _flags = {
    (1, true): (SmuflGlyphEnum.flag8thUp, -0.04),
    (2, true): (SmuflGlyphEnum.flag16thUp, -0.088),
    (3, true): (SmuflGlyphEnum.flag32ndUp, 0.376),
    (1, false): (SmuflGlyphEnum.flag8thDown, 0.132),
    (2, false): (SmuflGlyphEnum.flag16thDown, 0.128),
    (3, false): (SmuflGlyphEnum.flag32ndDown, -0.448),
  };

  void _ties(
    Canvas canvas,
    int s,
    ElementLayout el,
    HeadLayout h,
    Offset c,
    Color color,
  ) {
    final hw = Spacing.headWidth * sp;

    final dir = el.stemUp ? 1.0 : -1.0;
    void arc(double x0, double x1) {
      if (x1 - x0 < sp * 0.5) return;
      TieShape.paint(
        canvas,
        x0: x0,
        x1: x1,
        y: c.dy + dir * sp * 0.55,
        bend: dir * math.min(sp * 1.2, (x1 - x0) * 0.18 + sp * 0.3),
        sp: sp,
        color: color,
      );
    }

    if (h.note.tiesForward && el.tieToX != null) {
      arc(c.dx + hw * 0.4, el.tieToX! - hw * 0.5);
    }
    if (el.tieFromPreviousLine && h.note.tiedFromBefore) {
      arc(system.musicX - sp * 0.3, c.dx - hw * 0.5);
    }
  }

  @override
  bool shouldRepaint(SystemPainter old) =>
      old.system != system ||
      old.layout != layout ||
      old.colors != colors ||
      !listEquals(old.noteNames, noteNames);
}
