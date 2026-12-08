import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

import '../../fixtures/pcm16_fixture.dart';

void main() {
  const detector = PitchDetector();
  const config = PitchDetectionConfigEntity();
  const sampleRate = 44100;

  for (final frequency in [196.0, 293.66, 440.0, 659.25, 1318.51]) {
    test(
      'given a $frequency Hz sine when detecting then it finds $frequency Hz within 5 cents',
      () {
        final detected = detector.detectFrequency(
          sinePcm16(frequency),
          sampleRate,
          config,
        );

        expect(detected, isNotNull);
        expect(detected, closeTo(frequency, frequency * 0.003));
      },
    );
  }

  test('given silence when detecting then it returns null', () {
    final detected = detector.detectFrequency(
      Uint8List(8192),
      sampleRate,
      config,
    );

    expect(detected, isNull);
  });

  test(
    'given a sine below the RMS threshold when detecting then it returns null',
    () {
      final detected = detector.detectFrequency(
        sinePcm16(440, amplitude: 0.01),
        sampleRate,
        config,
      );

      expect(detected, isNull);
    },
  );

  test('given no bytes when detecting then it returns null', () {
    expect(detector.detectFrequency(Uint8List(0), sampleRate, config), isNull);
  });
}
