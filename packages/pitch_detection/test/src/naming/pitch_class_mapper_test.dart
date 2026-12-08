import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

void main() {
  const mapper = PitchClassMapper();

  test('given 440 Hz when mapping then it is A4 with no offset', () {
    final pitch = mapper.map(440);

    expect(pitch.pitchClass, PitchClassEnum.a);
    expect(pitch.octave, 4);
    expect(pitch.expectedFrequency, closeTo(440, 1e-9));
    expect(pitch.centsOffset, closeTo(0, 1e-9));
  });

  test('given 261.63 Hz when mapping then it is C4', () {
    final pitch = mapper.map(261.63);

    expect(pitch.pitchClass, PitchClassEnum.c);
    expect(pitch.octave, 4);
  });

  test('given 196 Hz when mapping then it is G3', () {
    final pitch = mapper.map(196);

    expect(pitch.pitchClass, PitchClassEnum.g);
    expect(pitch.octave, 3);
  });

  test('given 246.94 Hz when mapping then it is B3, not B4', () {
    final pitch = mapper.map(246.94);

    expect(pitch.pitchClass, PitchClassEnum.b);
    expect(pitch.octave, 3);
  });

  test(
    'given a frequency 20 cents sharp of A4 when mapping then the offset is +20',
    () {
      final pitch = mapper.map(445.12);

      expect(pitch.pitchClass, PitchClassEnum.a);
      expect(pitch.centsOffset, closeTo(20, 0.1));
    },
  );

  test(
    'given a frequency 40 cents flat of A4 when mapping then the offset is -40',
    () {
      final pitch = mapper.map(429.95);

      expect(pitch.pitchClass, PitchClassEnum.a);
      expect(pitch.centsOffset, closeTo(-40, 0.1));
    },
  );

  test('given A4 and middle C '
      'when mapped '
      'then their MIDI numbers are 69 and 60', () {
    const mapper = PitchClassMapper();

    expect(mapper.map(440).midiNumber, 69);
    expect(mapper.map(261.63).midiNumber, 60);
  });
}
