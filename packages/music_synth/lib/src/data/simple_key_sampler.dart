import 'dart:isolate';

import '../domain/contracts/key_sampler.dart';
import '../domain/entities/key_sample_entity.dart';
import '../domain/entities/synth_instrument_entity.dart';
import 'synth/piano_tone_synthesizer.dart';

// A light synth piano, no SoundFont needed: additive partials, each key
// dying away as a struck string does.
class SimpleKeySampler implements KeySampler {
  const SimpleKeySampler();

  static const piano = SynthInstrumentEntity(program: 0, name: 'Synth piano');

  @override
  Future<List<SynthInstrumentEntity>> instruments() async => const [piano];

  // A few seconds of number crunching: kept off the caller's isolate.
  @override
  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  }) async {
    if (instrument != piano) {
      throw ArgumentError.value(instrument.name, 'instrument', 'Not offered');
    }
    final tones = await Isolate.run(
      () => PianoToneSynthesizer.renderRange(lowest, highest),
    );
    return [for (final tone in tones) KeySampleEntity(tone)];
  }
}
