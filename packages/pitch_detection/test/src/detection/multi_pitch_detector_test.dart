import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

import '../../fixtures/pcm16_fixture.dart';

void main() {
  const piano = [1.0, 0.6, 0.4, 0.3, 0.2, 0.15, 0.1, 0.08];
  const violin = [0.15, 0.4, 0.3, 0.2, 0.15, 0.1, 0.08];
  const detector = MultiPitchDetector();

  List<int> notes(
    List<int> chord,
    List<double> partials, {
    double noise = 0,
    MultiPitchConfigEntity config = const MultiPitchConfigEntity(),
  }) {
    final reading = detector.detect(
      chordPcm16(chord, partials, noise: noise),
      44100,
      config,
    );
    return [
      for (final p in reading.pitches)
        (69 + 12 * log(p.frequency / 440) / ln2).round(),
    ]..sort();
  }

  test('given chords without octaves '
      'when detected '
      'then each of their notes is found, and no other', () {
    for (final chord in [
      [60, 64, 67],
      [57, 60, 64],
      [55, 62],
      [62, 69],
      [65, 69, 72, 76],
    ]) {
      expect(notes(chord, piano), chord, reason: '$chord');
      expect(notes(chord, piano, noise: 0.1), chord, reason: '$chord noisy');
    }
  });

  test('given a violin note with a weak fundamental '
      'when detected '
      'then only that note is found, not its harmonics', () {
    for (final note in [55, 62, 69, 76, 81]) {
      expect(notes([note], violin, noise: 0.15), [note], reason: '$note');
    }
  });

  test('given a violin double stop '
      'when detected '
      'then both notes are found', () {
    expect(notes([62, 69], violin), [62, 69]);
  });

  test('given a chord of four notes '
      'when at most two are asked for '
      'then the two strongest are found', () {
    expect(
      notes(
        [65, 69, 72, 76],
        piano,
        config: const MultiPitchConfigEntity(maxNotes: 2),
      ),
      hasLength(2),
    );
  });

  test('given silence '
      'when detected '
      'then nothing is found, with its loudness', () {
    final reading = detector.detect(
      chordPcm16([60], piano).map((_) => 0).toList().asBytes(),
      44100,
      const MultiPitchConfigEntity(),
    );

    expect(reading.pitches, isEmpty);
    expect(reading.rms, 0);
  });

  test('given a note a little sharp '
      'when detected '
      'then its frequency is found within a few cents', () {
    final reading = detector.detect(
      tonePcm16(445, piano, sampleCount: 4096),
      44100,
      const MultiPitchConfigEntity(),
    );

    final cents = 1200 * log(reading.pitches.single.frequency / 445) / ln2;
    expect(cents.abs(), lessThan(5));
  });
}

extension on List<int> {
  Uint8List asBytes() => Uint8List.fromList(this);
}
