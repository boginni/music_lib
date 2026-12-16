import 'package:flutter/foundation.dart';

import '../synth/piano_tone_synthesizer.dart';

/// The synth piano's keys, rendered on an isolate.
Future<List<Float32List>> renderPianoTones(int lowest, int highest) => compute(
  (_) => const PianoToneSynthesizer().renderRange(lowest, highest),
  null,
);
