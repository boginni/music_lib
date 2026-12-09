import 'dart:typed_data';

import 'synth_sound_enum.dart';

class SynthesizeParamsEntity {
  const SynthesizeParamsEntity({
    required this.notes,
    required this.program,
    this.sound = SynthSoundEnum.soundFont,
    this.percussion = false,
  });

  final Float64List notes;

  final int program;

  final SynthSoundEnum sound;

  final bool percussion;
}
