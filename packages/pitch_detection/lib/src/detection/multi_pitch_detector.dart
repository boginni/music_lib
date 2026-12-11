import 'dart:math' as math;
import 'dart:typed_data';

import '../entities/multi_pitch_config_entity.dart';
import '../entities/multi_pitch_reading_entity.dart';
import '../spectrum/fft.dart';

// The notes sounding together in a window, after Klapuri's iterative
// estimation and cancellation ("Multiple fundamental frequency estimation
// by summing harmonic amplitudes", 2006): every note in range is scored by
// the weighted sum of its partials in the spectrum; the strongest is taken
// and its partials are taken out of the spectrum (only as much as a smooth
// envelope allows, so a partial it shares with another note stays); then
// the next, until one is too weak. A longer window than one note needs
// (4096 samples at 44.1 kHz) resolves low notes a semitone apart.
class MultiPitchDetector {
  const MultiPitchDetector();

  // Klapuri's weights: lower partials and lower notes count more.
  static const _alpha = 52.0;
  static const _beta = 320.0;

  // A partial is looked for within a quarter tone of where it should be.
  static final _halfSemitone = math.pow(2, 0.5 / 12).toDouble();

  MultiPitchReadingEntity detect(
    Uint8List bytes,
    int sampleRate,
    MultiPitchConfigEntity config,
  ) {
    final count = bytes.length ~/ 2;
    if (count == 0) {
      return const MultiPitchReadingEntity(rms: 0);
    }
    final data = ByteData.sublistView(bytes);
    final samples = Float64List(count);
    var squares = 0.0;
    for (var i = 0; i < count; i++) {
      final value = data.getInt16(i * 2, Endian.little) / 32768;
      samples[i] = value;
      squares += value * value;
    }
    final rms = math.sqrt(squares / count);
    if (rms < config.silenceRmsThreshold) {
      return MultiPitchReadingEntity(rms: rms);
    }

    final spectrum = Fft.magnitudes(samples, pad: 2);
    final binHz = sampleRate / (2 * spectrum.length);
    // Compressed, so a loud low partial doesn't drown the rest.
    final residual = Float64List.fromList([
      for (final m in spectrum) math.sqrt(m),
    ]);

    final low = _note(config.minFrequency).ceil();
    final high = _note(config.maxFrequency).floor();
    final taken = <int>{};
    final reported = <double>[];
    final pitches = <({double frequency, double strength})>[];
    double? strongest;
    while (pitches.length < config.maxNotes &&
        taken.length < 2 * config.maxNotes) {
      _Candidate? best;
      for (var note = low; note <= high; note++) {
        if (taken.contains(note)) {
          continue;
        }
        final candidate = _score(residual, note, binHz, config.harmonics);
        if (candidate != null &&
            _hasFundamental(spectrum, candidate, config.minFundamental) &&
            (best == null || candidate.salience > best.salience)) {
          best = candidate;
        }
      }
      if (best == null || best.salience <= 0) {
        break;
      }
      final first = strongest ??= best.salience;
      if (best.salience < config.minStrength * first) {
        break;
      }
      taken.add(best.note);
      // Its partials found again from a neighbouring note: taken out, not
      // reported twice.
      final heard = _note(best.frequency);
      if (!reported.any((r) => (r - heard).abs() < 0.6)) {
        reported.add(heard);
        pitches.add((
          frequency: best.frequency,
          strength: best.salience / first,
        ));
      }
      final all = _score(residual, best.note, binHz, config.harmonics * 3);
      _cancel(residual, all!.partials);
    }
    return MultiPitchReadingEntity(rms: rms, pitches: pitches);
  }

  _Candidate? _score(Float64List spectrum, int note, double binHz, int count) {
    final f0 = 440 * math.pow(2, (note - 69) / 12).toDouble();
    final nyquist = binHz * spectrum.length;
    final partials = <(int, double)>[];
    var salience = 0.0;
    var weighted = 0.0;
    var weights = 0.0;
    for (var h = 1; h <= count; h++) {
      final centre = h * f0;
      if (centre * _halfSemitone >= nyquist) {
        break;
      }
      // Bins wholly within the quarter tone, or the nearest one.
      var lo = (centre / _halfSemitone / binHz).ceil();
      var hi = (centre * _halfSemitone / binHz).floor();
      if (lo > hi) {
        lo = hi = (centre / binHz).round();
      }
      lo = math.max(1, lo);
      hi = math.min(spectrum.length - 2, hi);
      var peak = lo;
      for (var k = lo + 1; k <= hi; k++) {
        if (spectrum[k] > spectrum[peak]) {
          peak = k;
        }
      }
      final amplitude = spectrum[peak];
      final weight = (f0 + _alpha) / (h * f0 + _beta);
      salience += weight * amplitude;
      partials.add((peak, amplitude));
      if (amplitude > 0) {
        weighted += weight * amplitude * _refine(spectrum, peak) * binHz / h;
        weights += weight * amplitude;
      }
    }
    if (partials.isEmpty || weights == 0) {
      return null;
    }
    final frequency = (weighted / weights).clamp(
      f0 / _halfSemitone,
      f0 * _halfSemitone,
    );
    return _Candidate(note, frequency, salience, partials);
  }

  // Whether the note's first partial stands out enough, in the spectrum as
  // heard (before other notes were taken out of it).
  bool _hasFundamental(
    Float64List spectrum,
    _Candidate candidate,
    double share,
  ) {
    if (share <= 0) {
      return true;
    }
    var strongest = 0.0;
    for (final (bin, _) in candidate.partials) {
      strongest = math.max(strongest, math.sqrt(spectrum[bin]));
    }
    final fundamental = math.sqrt(spectrum[candidate.partials.first.$1]);
    return strongest > 0 && fundamental >= share * strongest;
  }

  // The bin of a peak, between bins, by a parabola through it and its
  // neighbours.
  double _refine(Float64List spectrum, int k) {
    final before = spectrum[k - 1];
    final at = spectrum[k];
    final after = spectrum[k + 1];
    final denominator = before - 2 * at + after;
    if (denominator == 0 || at < before || at < after) {
      return k.toDouble();
    }
    return k + 0.5 * (before - after) / denominator;
  }

  // Takes each partial out down to a smooth envelope of its own and its
  // neighbours' level: a partial standing above them is shared with another
  // note, which keeps the rest.
  void _cancel(Float64List spectrum, List<(int, double)> partials) {
    for (var h = 0; h < partials.length; h++) {
      final (bin, amplitude) = partials[h];
      if (amplitude <= 0) {
        continue;
      }
      var sum = amplitude;
      var n = 1;
      if (h > 0) {
        sum += partials[h - 1].$2;
        n++;
      }
      if (h + 1 < partials.length) {
        sum += partials[h + 1].$2;
        n++;
      }
      final smooth = math.min(amplitude, sum / n);
      final keep = math.max(0.0, 1 - smooth / amplitude);
      // The main lobe of a Hann window, zero padded twice: 4 bins each way.
      for (var k = bin - 4; k <= bin + 4; k++) {
        if (k >= 0 && k < spectrum.length) {
          spectrum[k] *= keep;
        }
      }
    }
  }

  static double _note(double frequency) =>
      69 + 12 * math.log(frequency / 440) / math.ln2;
}

class _Candidate {
  const _Candidate(this.note, this.frequency, this.salience, this.partials);

  final int note;
  final double frequency;
  final double salience;
  final List<(int, double)> partials;
}
