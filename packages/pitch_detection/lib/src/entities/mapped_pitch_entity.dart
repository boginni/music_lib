import 'pitch_class_enum.dart';

class MappedPitchEntity {
  const MappedPitchEntity({
    required this.pitchClass,
    required this.octave,
    required this.expectedFrequency,
    required this.centsOffset,
  });

  final PitchClassEnum pitchClass;

  final int octave;

  final double expectedFrequency;

  final double centsOffset;

  int get midiNumber =>
      (octave + 1) * PitchClassEnum.values.length + pitchClass.index;
}
