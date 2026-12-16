import '../domain/contracts/key_sampler.dart';
import '../domain/entities/key_sample_entity.dart';
import '../domain/entities/synth_instrument_entity.dart';
import 'piano_tones/piano_tones_io.dart'
    if (dart.library.js_interop) 'piano_tones/piano_tones_web.dart';

class SimpleKeySampler implements KeySampler {
  const SimpleKeySampler();

  static const piano = SynthInstrumentEntity(program: 0, name: 'Synth piano');

  @override
  Future<List<SynthInstrumentEntity>> instruments() async => const [piano];

  @override
  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  }) async {
    if (instrument != piano) {
      throw ArgumentError.value(instrument.name, 'instrument', 'Not offered');
    }

    final tones = await renderPianoTones(lowest, highest);

    return [for (final tone in tones) KeySampleEntity(tone)];
  }
}
