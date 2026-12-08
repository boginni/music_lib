import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

PitchReadingEntity _at(double frequency, {double rms = 0.3}) =>
    PitchReadingEntity(rms: rms, frequency: frequency, clarity: 1);

void main() {
  test('given no rules when readings come then each pitch passes as is', () {
    final filter = PitchReadingFilter();

    expect(filter.next(_at(440)), closeTo(440, 1e-9));
    expect(filter.next(_at(880)), closeTo(880, 1e-9));
    expect(filter.next(const PitchReadingEntity(rms: 0.3)), isNull);
  });

  test('given a 20 dB gate '
      'when a window comes 30 dB under the loudest lately '
      'then it has no pitch, though one 10 dB under does', () {
    final filter = PitchReadingFilter(
      config: const PitchFilterConfigEntity(gateDecibels: 20),
    );

    filter.next(_at(440, rms: 0.3));

    expect(filter.next(_at(440, rms: 0.3 / 31.6)), isNull);
    expect(filter.next(_at(440, rms: 0.3 / 3.16)), closeTo(440, 1e-9));
  });

  test('given the gate looks back 2 windows '
      'when the loud one has gone by then a quiet one passes', () {
    final filter = PitchReadingFilter(
      config: const PitchFilterConfigEntity(gateDecibels: 20, gateWindows: 2),
    );

    filter
      ..next(_at(440, rms: 0.3))
      ..next(_at(440, rms: 0.01));

    expect(filter.next(_at(440, rms: 0.01)), closeTo(440, 1e-9));
  });

  group('given jumps over 100 cents need 2 windows', () {
    late PitchReadingFilter filter;

    setUp(() {
      filter = PitchReadingFilter(
        config: const PitchFilterConfigEntity(maxJumpCents: 100),
      );
      filter.next(_at(440));
    });

    test('when one window leaps an octave '
        'then it is dropped and the note goes on', () {
      expect(filter.next(_at(880)), isNull);
      expect(filter.next(_at(441)), closeTo(441, 1e-9));
    });

    test('when two windows agree on a new note then the second is taken', () {
      expect(filter.next(_at(660)), isNull);
      expect(filter.next(_at(661)), closeTo(661, 1e-9));
    });

    test('when it drifts within the limit then each is taken', () {
      expect(filter.next(_at(450)), closeTo(450, 1e-9));
    });

    test('when silence comes between then the new note starts at once', () {
      filter.next(const PitchReadingEntity(rms: 0));

      expect(filter.next(_at(880)), closeTo(880, 1e-9));
    });
  });

  test('given a median of 3 '
      'when one wild window comes between two steady ones '
      'then it is the steady pitch', () {
    final filter = PitchReadingFilter(
      config: const PitchFilterConfigEntity(median: 3),
    );

    filter.next(_at(440));
    filter.next(_at(1320));

    expect(filter.next(_at(440)), closeTo(440, 1e-9));
  });
}
