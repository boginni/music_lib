import 'dart:math';
import 'dart:typed_data';

import '../entities/pitch_detection_config_entity.dart';
import '../entities/pitch_method_enum.dart';
import '../entities/pitch_reading_entity.dart';
import 'records/pitch_clarity_record.dart';

class PitchDetector {
  const PitchDetector();

  double? detectFrequency(
    Uint8List bytes,
    int sampleRate,
    PitchDetectionConfigEntity config,
  ) => detect(bytes, sampleRate, config).frequency;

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

    final pitch = switch (config.method) {
      PitchMethodEnum.autocorrelation => _pitchByAutocorrelation(
        normalized,
        sampleRate,
        config,
      ),
      PitchMethodEnum.mcleod => _pitchByMcleod(normalized, sampleRate, config),
    };

    final frequency = pitch.frequency;
    final clarity = pitch.clarity;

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

  PitchClarityRecord _pitchByAutocorrelation(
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

    for (final sample in samples) {
      energy += sample * sample;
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
      return PitchClarityRecord(
        frequency: bestLag > 0 ? sampleRate / bestLag : null,
        clarity: clarity,
      );
    }

    final refinedLag = _refineLag(correlations, bestLag);

    return PitchClarityRecord(
      frequency: sampleRate / refinedLag,
      clarity: clarity,
    );
  }

  PitchClarityRecord _pitchByMcleod(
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

    var energy = 0.0;

    for (final sample in samples) {
      energy += 2 * sample * sample;
    }

    nsdf[0] = 1;

    for (var lag = 1; lag <= maxLag + 1; lag++) {
      energy -=
          samples[lag - 1] * samples[lag - 1] +
          samples[size - lag] * samples[size - lag];

      var correlation = 0.0;

      for (var i = 0; i < size - lag; i++) {
        correlation += samples[i] * samples[i + lag];
      }

      nsdf[lag] = energy <= 0 ? 0 : 2 * correlation / energy;
    }

    final peaks = <int>[];
    var lag = 1;

    while (lag <= maxLag && nsdf[lag] > 0) {
      lag++;
    }

    while (lag <= maxLag) {
      while (lag <= maxLag && nsdf[lag] <= 0) {
        lag++;
      }

      var bestLag = -1;

      while (lag <= maxLag && nsdf[lag] > 0) {
        if (bestLag < 0 || nsdf[lag] > nsdf[bestLag]) {
          bestLag = lag;
        }

        lag++;
      }

      if (bestLag >= minLag && bestLag < maxLag + 1) {
        peaks.add(bestLag);
      }
    }

    if (peaks.isEmpty) {
      return const PitchClarityRecord(clarity: 0);
    }

    final highest = peaks.map((p) => nsdf[p]).reduce(max);
    final chosen = peaks.firstWhere(
      (p) => nsdf[p] >= config.peakThreshold * highest,
    );
    final refined = chosen > 0 && chosen <= maxLag
        ? _refineLag(nsdf, chosen)
        : chosen.toDouble();

    return PitchClarityRecord(
      frequency: sampleRate / refined,
      clarity: nsdf[chosen].clamp(0.0, 1.0),
    );
  }

  double _refineLag(Float64List correlations, int lag) {
    final previousValue = correlations[lag - 1];
    final peakValue = correlations[lag];
    final nextValue = correlations[lag + 1];

    final denominator = previousValue - 2 * peakValue + nextValue;

    if (denominator == 0) {
      return lag.toDouble();
    }

    final offset = 0.5 * (previousValue - nextValue) / denominator;

    return lag + offset;
  }
}
