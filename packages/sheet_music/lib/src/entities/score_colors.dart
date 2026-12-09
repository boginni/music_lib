import 'package:flutter/material.dart';

class ScoreColors {
  const ScoreColors({
    required this.ink,
    required this.lines,
    required this.parts,
    this.paper = const Color(0xFFFCFBF8),
    this.playhead = const Color(0xFF1971C2),
    this.sounding = const Color(0xFFE03131),
    this.fontFamily,
  });

  static ScoreColors of(
    ColorScheme scheme,
    List<String> partIds, {
    String? fontFamily,
  }) {
    final sheet = sheetScheme(scheme);
    final vibrant = ColorScheme.fromSeed(
      seedColor: scheme.primary,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
    );
    return ScoreColors(
      fontFamily: fontFamily,
      paper: sheetPaper,
      ink: sheet.onSurfaceVariant,
      lines: sheet.outline,
      playhead: vibrant.primary,

      sounding: HSLColor.fromColor(
        vibrant.primary,
      ).withSaturation(1).withLightness(0.66).toColor(),
      parts: {
        for (final (i, id) in partIds.indexed) id: partColor(scheme, i),
      },
    );
  }

  final Color paper;
  final Color ink;
  final Color lines;

  final Color playhead;

  final Color sounding;
  final Map<String, Color> parts;

  final String? fontFamily;

  Color part(String id) => parts[id] ?? ink;

  @override
  bool operator ==(Object other) =>
      other is ScoreColors &&
      other.ink == ink &&
      other.lines == lines &&
      other.paper == paper &&
      other.playhead == playhead &&
      other.sounding == sounding &&
      other.fontFamily == fontFamily &&
      _sameParts(other.parts);

  bool _sameParts(Map<String, Color> other) =>
      other.length == parts.length &&
      parts.entries.every((e) => other[e.key] == e.value);

  @override
  int get hashCode => Object.hash(ink, lines, paper, parts.length);
}

const sheetDesk = Color(0xFF000000);
const sheetPaper = Color(0xFF000000);

ColorScheme sheetScheme(ColorScheme scheme) =>
    scheme.brightness == Brightness.dark
    ? scheme
    : ColorScheme.fromSeed(
        seedColor: scheme.primary,
        brightness: Brightness.dark,
      );

final _partColors = <(int, int), Color>{};

Color partColor(ColorScheme scheme, int index) {
  final seed = scheme.primary;
  return _partColors.putIfAbsent((seed.toARGB32(), index), () {
    final hsl = HSLColor.fromColor(seed);
    return ColorScheme.fromSeed(
      seedColor: hsl.withHue((hsl.hue + index * 137.508) % 360).toColor(),
      brightness: Brightness.dark,
    ).primary;
  });
}
