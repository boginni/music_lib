import 'dart:math' as math;
import 'dart:typed_data';

import 'entities/key_sample_entity.dart';

abstract final class HeldNoteRecorder {
  static const double _silence = 1e-6;

  static const double _steadyDb = 2.5;

  static KeySampleEntity? record(
    void Function(Float32List chunk) render, {
    required int sampleRate,
    required double frequency,
    required double maxSeconds,
  }) {
    final chunk = sampleRate ~/ 2;
    final maxChunks = math.max(1, (maxSeconds * 2).ceil());
    final out = Float32List(maxChunks * chunk);

    final energy = <double>[];
    var peak = 0.0;

    for (var c = 0; c < maxChunks; c++) {
      final end = (c + 1) * chunk;
      final view = Float32List.sublistView(out, c * chunk, end);
      render(view);
      var sum = 0.0;
      for (final s in view) {
        sum += s * s;
      }
      final level = sum / chunk;
      energy.add(level);
      peak = math.max(peak, level);

      if (peak == 0 && c >= 1) return null;
      if (peak > 0 && level < peak * _silence) {
        return KeySampleEntity(_fadeTail(out, end, sampleRate ~/ 50));
      }
      if (energy.length >= 8 && _isSteady(energy)) {
        return _loop(out, end, sampleRate, frequency);
      }
    }
    if (peak == 0) return null;

    return KeySampleEntity(_fadeTail(out, out.length, sampleRate));
  }

  static bool _isSteady(List<double> energy) {
    final n = energy.length;
    double mean(int from) =>
        energy.sublist(from, from + 4).reduce((a, b) => a + b) / 4;
    final recent = mean(n - 4);
    final before = mean(n - 8);
    if (recent == 0 || before == 0) return false;
    final db = 10 * math.log(recent / before) / math.ln10;
    return db.abs() < _steadyDb;
  }

  static KeySampleEntity _loop(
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
    final from = end - fade;
    for (var i = 0; i < fade; i++) {
      final mix = (i + 1) / fade;
      samples[from + i] =
          samples[from + i] * (1 - mix) + samples[from + i - length] * mix;
    }
    return KeySampleEntity(
      Float32List.fromList(samples.sublist(0, end)),
      loopStart: loopStart,
    );
  }

  static int _bestLength(
    Float32List samples,
    int from,
    int fade,
    int rough,
    int spread,
  ) {
    var best = rough;
    var bestScore = double.negativeInfinity;
    for (var length = rough - spread; length <= rough + spread; length++) {
      if (from - length < 0) continue;
      var score = 0.0;
      for (var i = 0; i < fade; i += 4) {
        score += samples[from + i] * samples[from + i - length];
      }
      if (score > bestScore) {
        bestScore = score;
        best = length;
      }
    }
    return best;
  }

  static Float32List _fadeTail(Float32List samples, int end, int length) {
    final result = Float32List.fromList(samples.sublist(0, end));
    final fade = math.min(length, end);
    for (var i = 0; i < fade; i++) {
      result[end - 1 - i] *= i / fade;
    }
    return result;
  }
}
