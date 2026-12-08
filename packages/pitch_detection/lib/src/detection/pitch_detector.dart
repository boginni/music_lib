import 'dart:math';
import 'dart:typed_data';

import '../entities/pitch_detection_config_entity.dart';
import '../entities/pitch_method_enum.dart';
import '../entities/pitch_reading_entity.dart';

class PitchDetector {
  const PitchDetector();

  double? detectFrequency(
    Uint8List bytes,
    int sampleRate,
    PitchDetectionConfigEntity config,
  ) => detect(bytes, sampleRate, config).frequency;

  // The window's loudness, and its pitch and clarity by the config's method;
  // no pitch below the silence threshold or the clarity asked for.
  PitchReadingEntity detect(
    Uint8List bytes,
    int sampleRate,
    PitchDetectionConfigEntity config,
  ) {
    final samples = _decodePcm16(bytes);

    if (samples.isEmpty) {
      return const PitchReadingEntity(rms: 0);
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
      return PitchReadingEntity(rms: rms);
    }

    final (frequency, clarity) = switch (config.method) {
      PitchMethodEnum.autocorrelation => _autocorrelate(
        normalized,
        sampleRate,
        config,
      ),
      PitchMethodEnum.mcleod => _mcleod(normalized, sampleRate, config),
    };

    if (frequency == null || clarity < config.minClarity) {
      return PitchReadingEntity(rms: rms, clarity: clarity);
    }
    return PitchReadingEntity(rms: rms, frequency: frequency, clarity: clarity);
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

  (double?, double) _autocorrelate(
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

    var energy = 0.0;
    for (final s in samples) {
      energy += s * s;
    }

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

    final clarity = energy == 0
        ? 0.0
        : (bestCorrelation / energy).clamp(0.0, 1.0);

    if (bestLag <= minLag || bestLag >= maxLag) {
      return (bestLag > 0 ? sampleRate / bestLag : null, clarity);
    }

    final refinedLag = _refineLag(correlations, bestLag);

    return (sampleRate / refinedLag, clarity);
  }

  // McLeod and Wyvill's "A smarter way to find pitch" (2005): the normalized
  // square difference n(lag) = 2 r(lag) / m(lag) runs from 1 down to -1, and
  // its peaks don't shrink with the lag as raw autocorrelation's do.
  (double?, double) _mcleod(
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

    final nsdf = Float64List(maxLag + 2);
    var m = 0.0;
    for (final s in samples) {
      m += 2 * s * s;
    }
    nsdf[0] = 1;
    for (var lag = 1; lag <= maxLag + 1; lag++) {
      m -=
          samples[lag - 1] * samples[lag - 1] +
          samples[size - lag] * samples[size - lag];
      var r = 0.0;
      for (var i = 0; i < size - lag; i++) {
        r += samples[i] * samples[i + lag];
      }
      nsdf[lag] = m <= 0 ? 0 : 2 * r / m;
    }

    // The highest point of each positive stretch after the first dip.
    final peaks = <int>[];
    var lag = 1;
    while (lag <= maxLag && nsdf[lag] > 0) {
      lag++;
    }
    while (lag <= maxLag) {
      while (lag <= maxLag && nsdf[lag] <= 0) {
        lag++;
      }
      var best = -1;
      while (lag <= maxLag && nsdf[lag] > 0) {
        if (best < 0 || nsdf[lag] > nsdf[best]) {
          best = lag;
        }
        lag++;
      }
      if (best >= minLag && best < maxLag + 1) {
        peaks.add(best);
      }
    }
    if (peaks.isEmpty) {
      return (null, 0.0);
    }

    final highest = peaks.map((p) => nsdf[p]).reduce(max);
    final chosen = peaks.firstWhere(
      (p) => nsdf[p] >= config.peakThreshold * highest,
    );
    final refined = chosen > 0 && chosen <= maxLag
        ? _refineLag(nsdf, chosen)
        : chosen.toDouble();
    return (sampleRate / refined, nsdf[chosen].clamp(0.0, 1.0));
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
