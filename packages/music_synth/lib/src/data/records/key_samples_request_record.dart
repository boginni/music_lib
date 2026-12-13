import 'dart:isolate';

import '../../domain/entities/synth_instrument_entity.dart';

final class KeySamplesRequestRecord {
  const KeySamplesRequestRecord({
    required this.reply,
    required this.instrument,
    required this.lowest,
    required this.highest,
  });

  final SendPort reply;
  final SynthInstrumentEntity instrument;
  final int lowest;
  final int highest;
}
