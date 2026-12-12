import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

void main() {
  final light = ColorScheme.fromSeed(seedColor: Colors.indigo);
  final dark = ColorScheme.fromSeed(
    seedColor: Colors.indigo,
    brightness: Brightness.dark,
  );

  test('given a light theme '
      'when the colors are made without following it '
      'then the paper is black, as before', () {
    expect(ScoreColors.of(light, const []).paper, sheetPaper);
  });

  test('given a light theme followed '
      'when the colors are made '
      'then the paper is white and the notes and lines black', () {
    final colors = ScoreColors.of(light, const ['p1'], followTheme: true);

    expect(colors.paper, sheetLightPaper);
    expect(colors.ink, sheetLightInk);
    expect(colors.lines, sheetLightInk);
    expect(
      ThemeData.estimateBrightnessForColor(colors.part('p1')),
      Brightness.dark,
    );
  });

  test('given a dark theme followed '
      'when the colors are made '
      'then they are the black sheet', () {
    expect(
      ScoreColors.of(dark, const ['p1'], followTheme: true),
      ScoreColors.of(dark, const ['p1']),
    );
  });
}
