import 'dart:math' as math;
import 'dart:typed_data';

import 'entities/key_sample_entity.dart';

class HeldNoteReader {
  const HeldNoteReader();

  static const double _silence = 1e-6;

  static const double _steadyDb = 2.5;

  KeySampleEntity? record(
    void Function(Float32List chunk) render, {
    required int sampleRate,
    required double frequency,
    required double maxSeconds,
  }) {
    final chunk = sampleRate ~/ 2;

    final maxChunks = math.max(1, (maxSeconds * 2).ceil());
    final samples = Float32List(maxChunks * chunk);

    final energy = <double>[];
    var peak = 0.0;

    for (var chunkIndex = 0; chunkIndex < maxChunks; chunkIndex++) {
      final end = (chunkIndex + 1) * chunk;
      final view = Float32List.sublistView(samples, chunkIndex * chunk, end);

      render(view);

      var sum = 0.0;

      for (final sample in view) {
        sum += sample * sample;
      }

      final level = sum / chunk;

      energy.add(level);
      peak = math.max(peak, level);

      if (peak == 0 && chunkIndex >= 1) return null;

      if (peak > 0 && level < peak * _silence) {
        return KeySampleEntity(_fadeTail(samples, end, sampleRate ~/ 50));
      }

      if (energy.length >= 8 && _isSteady(energy)) {
        return _findLoop(samples, end, sampleRate, frequency);
      }
    }

    if (peak == 0) return null;

    return KeySampleEntity(_fadeTail(samples, samples.length, sampleRate));
  }

  bool _isSteady(List<double> energy) {
    final count = energy.length;

    double mean(int start) =>
        energy.sublist(start, start + 4).reduce((a, b) => a + b) / 4;

    final recentLevel = mean(count - 4);
    final earlierLevel = mean(count - 8);

    if (recentLevel == 0 || earlierLevel == 0) return false;

    final db = 10 * math.log(recentLevel / earlierLevel) / math.ln10;

    return db.abs() < _steadyDb;
  }

  KeySampleEntity _findLoop(
    Float32List samples,
    int end,
    int sampleRate,
    double frequency,
  ) {
    final fade = sampleRate ~/ 4;

    final period = sampleRate / frequency;

    final cycles = math.max(1, (sampleRate / period).round());
    final rough = (cycles * period).round();
    final length = _bestLength(
      samples,
      end - fade,
      fade,
      rough,
      math.min(period ~/ 2, rough ~/ 8),
    );

    final loopStart = end - length;

    final fadeStart = end - fade;

    for (var i = 0; i < fade; i++) {
      final mix = (i + 1) / fade;

      samples[fadeStart + i] =
          samples[fadeStart + i] * (1 - mix) +
          samples[fadeStart + i - length] * mix;
    }

    return KeySampleEntity(
      Float32List.fromList(samples.sublist(0, end)),
      loopStart: loopStart,
    );
  }

  int _bestLength(
    Float32List samples,
    int start,
    int fade,
    int rough,
    int spread,
  ) {
    var bestLength = rough;

    var bestScore = double.negativeInfinity;

    for (var length = rough - spread; length <= rough + spread; length++) {
      if (start - length < 0) continue;

      var score = 0.0;

      for (var i = 0; i < fade; i += 4) {
        score += samples[start + i] * samples[start + i - length];
      }

      if (score > bestScore) {
        bestScore = score;
        bestLength = length;
      }
    }

    return bestLength;
  }

  Float32List _fadeTail(Float32List samples, int end, int length) {
    final result = Float32List.fromList(samples.sublist(0, end));
    final fade = math.min(length, end);

    for (var i = 0; i < fade; i++) {
      result[end - 1 - i] *= i / fade;
    }

    return result;
  }
}
