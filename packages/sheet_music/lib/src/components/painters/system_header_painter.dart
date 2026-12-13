import 'package:flutter/material.dart';
import '../../entities/score_entity.dart';
import '../../entities/clef_enum.dart';
import '../../entities/score_colors.dart';
import '../../layout/score_layout.dart';
import '../../layout/spacing_settings.dart';
import 'glyph_painter.dart';
import 'smufl_glyph_enum.dart';

/// What stands left of the music: part names, braces, clefs, key and time
/// signatures, and the number of the first bar.
class SystemHeaderPainter {
  const SystemHeaderPainter(
    this.layout,
    this.system,
    this.glyphs, {
    required this.colors,
  });

  final ScoreLayout layout;
  final SystemLayout system;
  final GlyphPainter glyphs;
  final ScoreColors colors;

  Color get ink => colors.ink;

  ScoreEntity get score => layout.score;

  double get sp => layout.sp;

  double staffY(int staff, num position) =>
      system.staffTops[staff] + (8 - position) * sp / 2;

  void paintLabels(Canvas canvas) {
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

    for (var staffIndex = 0; staffIndex < score.staves.length; staffIndex++) {
      if (!labelled.contains(staffIndex)) {
        label(
          staffIndex,
          score.staves[staffIndex].abbreviation,
          system.staffTops[staffIndex] + 2 * sp,
        );
      }
    }
  }

  void paintBrace(Canvas canvas, double x, double top, double bottom) {
    const brace = SmuflGlyphEnum.brace;
    final scale = (bottom - top) / (brace.top * sp);

    glyphs.paint(
      canvas,
      brace,
      Offset(x - brace.right * scale * sp, bottom),
      ink,
      scale: scale,
    );
  }

  void paintBarNumber(Canvas canvas) {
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

  void paintStaffHeader(Canvas canvas, int staffIndex) {
    final staff = score.staves[staffIndex];
    final treble = staff.clef == ClefEnum.treble;

    final percussion = staff.clef == ClefEnum.percussion;

    var x = system.headerX + sp * 0.5;

    if (percussion) {
      final bar = Paint()
        ..color = ink
        ..strokeWidth = sp * 0.45;

      for (final dx in [sp * 0.6, sp * 1.5]) {
        canvas.drawLine(
          Offset(x + dx, staffY(staffIndex, 6)),
          Offset(x + dx, staffY(staffIndex, 2)),
          bar,
        );
      }
    } else if (treble) {
      glyphs.paint(
        canvas,
        SmuflGlyphEnum.gClef,
        Offset(x, staffY(staffIndex, 2)),
        ink,
      );
    } else if (staff.clef == ClefEnum.alto) {
      glyphs.paint(
        canvas,
        SmuflGlyphEnum.cClef,
        Offset(x, staffY(staffIndex, 4)),
        ink,
      );
    } else {
      glyphs.paint(
        canvas,
        SmuflGlyphEnum.fClef,
        Offset(x, staffY(staffIndex, 6)),
        ink,
      );

      if (staff.clef == ClefEnum.bass8vb) {
        glyphs.paintCentered(
          canvas,
          SmuflGlyphEnum.clef8,
          Offset(
            x + SmuflGlyphEnum.fClef.width * sp / 2,
            staffY(staffIndex, -1.5),
          ),
          ink,
        );
      }
    }

    x += spacing.clef * sp;

    const sharpPos = [8, 5, 9, 6, 3, 7, 4];

    const flatPos = [4, 7, 3, 6, 2, 5, 1];

    final shift = switch (staff.clef) {
      ClefEnum.treble || ClefEnum.percussion => 0,
      ClefEnum.alto => -1,
      ClefEnum.bass || ClefEnum.bass8vb => -2,
    };

    final accidentalCount = percussion ? 0 : score.sharps.abs();

    for (var i = 0; i < accidentalCount; i++) {
      final position = (score.sharps > 0 ? sharpPos : flatPos)[i] + shift;

      glyphs.paintAccidental(
        canvas,
        score.sharps > 0 ? '#' : 'b',
        x,
        staffY(staffIndex, position),
        ink,
      );

      x += spacing.keyAccidental * sp;
    }

    if (system.first) {
      final cx = x + sp * 1.1;

      _paintTimeSignature(
        canvas,
        '${score.beatsPerBar}',
        cx,
        staffY(staffIndex, 6),
      );
      _paintTimeSignature(canvas, '4', cx, staffY(staffIndex, 2));
    }
  }

  void _paintTimeSignature(Canvas canvas, String digits, double cx, double y) {
    final digitGlyphs = [
      for (final digit in digits.codeUnits)
        SmuflGlyphEnum.timeSig(digit - 0x30),
    ];
    var x = cx - digitGlyphs.fold(0.0, (w, g) => w + g.width) * sp / 2;

    for (final glyph in digitGlyphs) {
      glyphs.paint(canvas, glyph, Offset(x - glyph.left * sp, y), ink);
      x += glyph.width * sp;
    }
  }
}
