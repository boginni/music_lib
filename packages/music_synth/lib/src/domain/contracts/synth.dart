import 'dart:typed_data';

import '../entities/synth_instrument_entity.dart';
import '../entities/synthesize_params_entity.dart';

abstract interface class Synth {
  Future<List<SynthInstrumentEntity>> instruments();

  Future<Int16List> synthesize(SynthesizeParamsEntity params);
}
