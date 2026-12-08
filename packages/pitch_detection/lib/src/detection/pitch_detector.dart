import 'dart:math';
import 'dart:typed_data';

import '../entities/pitch_detection_config_entity.dart';

class PitchDetector {
  const PitchDetector();

  double? detectFrequency(
    Uint8List bytes,
    int sampleRate,
    PitchDetectionConfigEntity config,
  ) {
    final samples = _decodePcm16(bytes);

    if (samples.isEmpty) {
      return null;
    }

    final normalized = Float64List(samples.length);
    var sumSquares = 0.0;

    for (var i = 0; i < samples.length; i++) {
      final value = samples[i] / 32768;
      normalized[i] = value;
      sumSquares += value * value;
    }

    final rms = sqrt(sumSquares / samples.length);

    if (rms < config.silenceRmsThreshold) {
      return null;
    }

    return _autocorrelate(normalized, sampleRate, config);
  }

  Int16List _decodePcm16(Uint8List bytes) {
    final sampleCount = bytes.length ~/ 2;
    final byteData = ByteData.sublistView(bytes);
    final samples = Int16List(sampleCount);

    for (var i = 0; i < sampleCount; i++) {
      samples[i] = byteData.getInt16(i * 2, Endian.little);
    }

    return samples;
  }

  double? _autocorrelate(
    Float64List samples,
    int sampleRate,
    PitchDetectionConfigEntity config,
  ) {
    final size = samples.length;
    final minLag = (sampleRate / config.maxFrequency).floor().clamp(
      1,
      size - 2,
    );
    final maxLag = (sampleRate / config.minFrequency).ceil().clamp(
      minLag + 1,
      size - 2,
    );

    final correlations = Float64List(maxLag + 2);
    var bestLag = -1;
    var bestCorrelation = 0.0;

    for (var lag = minLag; lag <= maxLag; lag++) {
      var correlation = 0.0;

      for (var i = 0; i < size - lag; i++) {
        correlation += samples[i] * samples[i + lag];
      }

      correlations[lag] = correlation;

      if (correlation > bestCorrelation) {
        bestCorrelation = correlation;
        bestLag = lag;
      }
    }

    if (bestLag <= minLag || bestLag >= maxLag) {
      return bestLag > 0 ? sampleRate / bestLag : null;
    }

    final refinedLag = _refineLag(correlations, bestLag);

    return sampleRate / refinedLag;
  }

  double _refineLag(Float64List correlations, int lag) {
    final before = correlations[lag - 1];
    final at = correlations[lag];
    final after = correlations[lag + 1];

    final denominator = before - 2 * at + after;

    if (denominator == 0) {
      return lag.toDouble();
    }

    final offset = 0.5 * (before - after) / denominator;

    return lag + offset;
  }
}
