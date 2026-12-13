import 'dart:isolate';

import '../../domain/entities/synth_instrument_entity.dart';

final class KeySamplerReadyRecord {
  const KeySamplerReadyRecord({
    required this.requests,
    required this.instruments,
  });

  final SendPort requests;
  final List<SynthInstrumentEntity> instruments;
}
