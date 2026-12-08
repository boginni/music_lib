import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../domain/entities/synth_instrument_entity.dart';
import '../domain/entities/synthesize_params_entity.dart';
import 'synth/wavetable_drums.dart';
import 'synth/wavetable_synth.dart' as wavetable;
import '../domain/contracts/synth.dart';

// The light built-in synth: no SoundFont, instant to start.
class SimpleSynth implements Synth {
  const SimpleSynth();

  @override
  Future<List<SynthInstrumentEntity>> instruments() async => [
    for (final e in wavetable.instruments.entries)
      SynthInstrumentEntity(program: e.key, name: e.value.$1),
    const SynthInstrumentEntity(program: 0, name: 'Kit', percussion: true),
  ];

  @override
  Future<Int16List> synthesize(SynthesizeParamsEntity params) {
    if (params.percussion) {
      return compute(synthesizeDrums, params.notes);
    }
    return compute(_render, (params.notes, params.program));
  }

  static Int16List _render((Float64List, int) args) =>
      wavetable.synthesize(args.$1, args.$2);
}
