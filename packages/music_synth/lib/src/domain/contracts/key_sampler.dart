import '../entities/key_sample_entity.dart';
import '../entities/synth_instrument_entity.dart';

abstract interface class KeySampler {
  Future<List<SynthInstrumentEntity>> instruments();

  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  });
}
