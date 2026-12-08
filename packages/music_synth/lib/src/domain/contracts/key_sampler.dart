import '../entities/key_sample_entity.dart';
import '../entities/synth_instrument_entity.dart';

// Instruments as one sample per key, for players that start a key the moment
// it is pressed (a MIDI keyboard) rather than render a whole part.
abstract interface class KeySampler {
  Future<List<SynthInstrumentEntity>> instruments();

  // Keys `lowest` to `highest`, in order; null for a key the instrument has
  // no sound for.
  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  });
}
