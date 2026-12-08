import 'dart:typed_data';

import 'entities/synth_instrument_entity.dart';
import 'entities/synth_sound_enum.dart';
import 'entities/synthesize_params_entity.dart';
import 'contracts/synth.dart';

// Both sounds behind one object: each request says which one plays it.
class MusicSynth {
  const MusicSynth(this.soundFont, this.simple);

  final Synth soundFont;
  final Synth simple;

  Synth of(SynthSoundEnum sound) => switch (sound) {
    SynthSoundEnum.soundFont => soundFont,
    SynthSoundEnum.simple => simple,
  };

  Future<List<SynthInstrumentEntity>> instruments(SynthSoundEnum sound) =>
      of(sound).instruments();

  Future<Int16List> synthesize(SynthesizeParamsEntity params) =>
      of(params.sound).synthesize(params);
}
