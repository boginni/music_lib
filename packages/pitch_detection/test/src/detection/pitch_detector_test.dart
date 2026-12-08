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

  group('given the McLeod method', () {
    const mcleod = PitchDetectionConfigEntity(method: PitchMethodEnum.mcleod);

    for (final frequency in [196.0, 293.66, 440.0, 659.25, 1318.51]) {
      test('when detecting a $frequency Hz sine '
          'then it finds it within 5 cents, clearly', () {
        final reading = detector.detect(
          sinePcm16(frequency),
          sampleRate,
          mcleod,
        );

        expect(reading.frequency, closeTo(frequency, frequency * 0.003));
        expect(reading.clarity, greaterThan(0.95));
      });
    }

    test('when the fundamental is weaker than its harmonics '
        'then it still finds the fundamental', () {
      final reading = detector.detect(
        tonePcm16(196, [0.1, 0.4, 0.3, 0.2]),
        sampleRate,
        mcleod,
      );

      expect(reading.frequency, closeTo(196, 196 * 0.003));
    });

    test('when it hears noise with a clarity floor '
        'then it finds no pitch, but tells how loud it was', () {
      final reading = detector.detect(
        tonePcm16(440, [0], noise: 0.5),
        sampleRate,
        mcleod.copyWith(minClarity: 0.5),
      );

      expect(reading.frequency, isNull);
      expect(reading.clarity, lessThan(0.5));
      expect(reading.rms, greaterThan(0.2));
    });
  });

  test('given autocorrelation with a clarity floor '
      'when it hears noise then it finds no pitch', () {
    final reading = detector.detect(
      tonePcm16(440, [0], noise: 0.5),
      sampleRate,
      config.copyWith(minClarity: 0.5),
    );

    expect(reading.frequency, isNull);
  });
}
