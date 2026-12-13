import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/pcm_format.dart';

class PianoToneSynthesizer {
  const PianoToneSynthesizer();

  static const int sampleRate = pcmSampleRate;
  static const int _maxPartials = 12;

  List<Float32List> renderRange(int lowest, int highest) => [
    for (var note = lowest; note <= highest; note++) render(note),
  ];

  Float32List render(int note) {
    final frequency = 440 * math.pow(2, (note - 69) / 12).toDouble();

    final height = ((note - 21) / 87).clamp(0.0, 1.0);

    final seconds = 5.0 - 3.2 * height;
    final length = (seconds * sampleRate).round();
    final samples = Float64List(length);

    final rollOff = 1.1 + 1.2 * height;

    final inharmonicity = 0.0001 + 0.0006 * height;

    final fundamentalDecay = seconds / 4;

    for (var harmonic = 1; harmonic <= _maxPartials; harmonic++) {
      final partial =
          frequency *
          harmonic *
          math.sqrt(1 + inharmonicity * harmonic * harmonic);

      if (partial > sampleRate * 0.45) break;

      final step = 2 * math.pi * partial / sampleRate;

      final decay = fundamentalDecay / (1 + 0.35 * (harmonic - 1));
      final decayPerSample = math.exp(-1 / (decay * sampleRate));

      var amplitude = 1 / math.pow(harmonic, rollOff);

      for (var i = 0; i < length; i++) {
        samples[i] += amplitude * math.sin(step * i);

        amplitude *= decayPerSample;
      }
    }

    final attack = (0.004 * sampleRate).round();
    final release = (0.06 * sampleRate).round();
    var peak = 0.0;

    for (var i = 0; i < length; i++) {
      if (i < attack) samples[i] *= i / attack;

      if (i >= length - release) samples[i] *= (length - i) / release;
      peak = math.max(peak, samples[i].abs());
    }

    final gain = 0.9 / peak;

    return Float32List.fromList([for (final sample in samples) sample * gain]);
  }
}
