import 'dart:typed_data';

import 'synth_sound_enum.dart';

class SynthesizeParamsEntity {
  const SynthesizeParamsEntity({
    required this.notes,
    required this.program,
    this.sound = SynthSoundEnum.soundFont,
    this.percussion = false,
  });

  // Flat triples: start seconds, end seconds, MIDI key, start, ...
  final Float64List notes;

  // A General MIDI program (GeneralMidiInstrumentEnum.x.program), or a kit.
  final int program;

  final SynthSoundEnum sound;

  // Notes are General MIDI drum keys and program is a kit.
  final bool percussion;
}
