import 'package:flutter/material.dart';

import 'records/part_color_record.dart';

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

  /// The paper is black whatever the theme, unless followTheme: then a light
  /// theme gets white paper and black ink.
  static ScoreColors of(
    ColorScheme scheme,
    List<String> partIds, {
    String? fontFamily,
    bool followTheme = false,
  }) {
    if (followTheme && scheme.brightness == Brightness.light) {
      return _lightColors(scheme, partIds, fontFamily: fontFamily);
    }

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
        for (var i = 0; i < partIds.length; i++)
          partIds[i]: partColor(scheme, i),
      },
    );
  }

  static ScoreColors _lightColors(
    ColorScheme scheme,
    List<String> partIds, {
    String? fontFamily,
  }) {
    final vibrant = ColorScheme.fromSeed(
      seedColor: scheme.primary,
      dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
    );

    return ScoreColors(
      fontFamily: fontFamily,
      paper: sheetLightPaper,
      ink: sheetLightInk,
      lines: sheetLightInk,
      playhead: vibrant.primary,
      sounding: HSLColor.fromColor(
        vibrant.primary,
      ).withSaturation(1).withLightness(0.45).toColor(),
      parts: {
        for (var i = 0; i < partIds.length; i++)
          partIds[i]: partColor(scheme, i, brightness: Brightness.light),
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

  bool _sameParts(Map<String, Color> otherParts) =>
      otherParts.length == parts.length &&
      parts.entries.every((e) => otherParts[e.key] == e.value);

  @override
  int get hashCode => Object.hash(ink, lines, paper, parts.length);
}

const sheetDesk = Color(0xFF000000);
const sheetPaper = Color(0xFF000000);
const sheetLightPaper = Color(0xFFFFFFFF);
const sheetLightInk = Color(0xFF000000);

ColorScheme sheetScheme(ColorScheme scheme, {bool followTheme = false}) =>
    scheme.brightness == Brightness.dark || followTheme
    ? scheme
    : ColorScheme.fromSeed(
        seedColor: scheme.primary,
        brightness: Brightness.dark,
      );

final _partColors = <PartColorRecord, Color>{};

Color partColor(
  ColorScheme scheme,
  int index, {
  Brightness brightness = Brightness.dark,
}) {
  final seed = scheme.primary;

  return _partColors.putIfAbsent(
    PartColorRecord(
      seed: seed.toARGB32(),
      index: index,
      brightness: brightness,
    ),
    () {
      final hsl = HSLColor.fromColor(seed);

      return ColorScheme.fromSeed(
        seedColor: hsl.withHue((hsl.hue + index * 137.508) % 360).toColor(),
        brightness: brightness,
      ).primary;
    },
  );
}
