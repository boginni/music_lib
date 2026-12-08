import 'dart:typed_data';

import 'package:music_synth/music_synth.dart';

class FakeSynth implements Synth {
  FakeSynth(this.name);

  final String name;
  final requests = <SynthesizeParamsEntity>[];

  @override
  Future<List<SynthInstrumentEntity>> instruments() async => [
    SynthInstrumentEntity(program: 0, name: name),
  ];

  @override
  Future<Int16List> synthesize(SynthesizeParamsEntity params) async {
    requests.add(params);
    return Int16List(2);
  }
}
