import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../domain/entities/synth_instrument_entity.dart';
import '../domain/entities/synthesize_params_entity.dart';
import 'synth/wavetable_drums.dart';
import 'synth/wavetable_synth.dart' as wavetable;
import '../domain/contracts/synth.dart';
import 'records/program_notes_record.dart';

class SimpleSynth implements Synth {
  const SimpleSynth();

  @override
  Future<List<SynthInstrumentEntity>> instruments() async => [
    for (final entry in wavetable.instruments.entries)
      SynthInstrumentEntity(program: entry.key, name: entry.value.name),
    const SynthInstrumentEntity(program: 0, name: 'Kit', percussion: true),
  ];

  @override
  Future<Int16List> synthesize(SynthesizeParamsEntity params) {
    if (params.percussion) {
      return compute(synthesizeDrums, params.notes);
    }

    return compute(
      _renderNotes,
      ProgramNotesRecord(notes: params.notes, program: params.program),
    );
  }

  static Int16List _renderNotes(ProgramNotesRecord track) =>
      wavetable.synthesize(track.notes, track.program);
}
