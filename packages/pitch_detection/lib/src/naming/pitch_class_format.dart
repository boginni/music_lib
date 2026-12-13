import 'dart:math';

import '../entities/mapped_pitch_entity.dart';
import '../entities/pitch_class_enum.dart';

class PitchClassFormat {
  const PitchClassFormat();

  static const _a4Frequency = 440.0;
  static const _a4MidiNumber = 69;

  MappedPitchEntity map(double frequency) {
    final pitchClassCount = PitchClassEnum.values.length;

    final semitonesFromA4 = (12 * (log(frequency / _a4Frequency) / ln2))
        .round();
    final expectedFrequency = _a4Frequency * pow(2, semitonesFromA4 / 12);
    final centsOffset = 1200 * (log(frequency / expectedFrequency) / ln2);

    final midiNumber = _a4MidiNumber + semitonesFromA4;
    final pitchClass = PitchClassEnum.values[midiNumber % pitchClassCount];

    final octave = (midiNumber ~/ pitchClassCount) - 1;

    return MappedPitchEntity(
      pitchClass: pitchClass,
      octave: octave,
      expectedFrequency: expectedFrequency,
      centsOffset: centsOffset,
    );
  }
}
