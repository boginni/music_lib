import 'dart:math' as math;
import 'dart:typed_data';

import '../entities/multi_pitch_config_entity.dart';
import '../entities/multi_pitch_reading_entity.dart';
import '../spectrum/fft.dart';
import '../entities/records/pitch_strength_record.dart';
import 'records/partial_record.dart';

/// The notes sounding together in a window, after Klapuri's iterative
/// estimation and cancellation ("Multiple fundamental frequency estimation
/// by summing harmonic amplitudes", 2006): every note in range is scored by
/// the weighted sum of its partials in the spectrum; the strongest is taken
/// and its partials are taken out of the spectrum (only as much as a smooth
/// envelope allows, so a partial it shares with another note stays); then
/// the next, until one is too weak. A longer window than one note needs
/// (4096 samples at 44.1 kHz) resolves low notes a semitone apart.
///
/// The spectrum is compressed first (its square root), so a loud low partial
/// doesn't drown the rest. A note whose partials are found again from a
/// neighbouring one is taken out, not reported twice.
class MultiPitchDetector {
  const MultiPitchDetector();

  /// Klapuri's weights: lower partials and lower notes count more.
  static const _alpha = 52.0;
  static const _beta = 320.0;

  /// A partial is looked for within a quarter tone of where it should be.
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

    final spectrum = fftMagnitudes(samples, pad: 2);
    final binHz = sampleRate / (2 * spectrum.length);

    final residual = Float64List.fromList([
      for (final magnitude in spectrum) math.sqrt(magnitude),
    ]);

    final low = _noteOf(config.minFrequency).ceil();

    final high = _noteOf(config.maxFrequency).floor();
    final taken = <int>{};
    final reported = <double>[];
    final pitches = <PitchStrengthRecord>[];
    double? strongest;

    while (pitches.length < config.maxNotes &&
        taken.length < 2 * config.maxNotes) {
      _CandidateEntity? bestCandidate;

      for (var note = low; note <= high; note++) {
        if (taken.contains(note)) {
          continue;
        }

        final candidate = _scoreNote(residual, note, binHz, config.harmonics);

        if (candidate != null &&
            _hasFundamental(spectrum, candidate, config.minFundamental) &&
            (bestCandidate == null ||
                candidate.salience > bestCandidate.salience)) {
          bestCandidate = candidate;
        }
      }

      if (bestCandidate == null || bestCandidate.salience <= 0) {
        break;
      }

      final strongestSalience = strongest ??= bestCandidate.salience;

      if (bestCandidate.salience < config.minStrength * strongestSalience) {
        break;
      }

      taken.add(bestCandidate.note);

      final heardNote = _noteOf(bestCandidate.frequency);

      if (!reported.any((r) => (r - heardNote).abs() < 0.6)) {
        reported.add(heardNote);
        pitches.add(
          PitchStrengthRecord(
            frequency: bestCandidate.frequency,
            strength: bestCandidate.salience / strongestSalience,
          ),
        );
      }

      final fullScore = _scoreNote(
        residual,
        bestCandidate.note,
        binHz,
        config.harmonics * 3,
      );

      _takeOut(residual, fullScore!.partials);
    }

    return MultiPitchReadingEntity(rms: rms, pitches: pitches);
  }

  /// A partial is the highest of the bins wholly within the quarter tone, or the
  /// nearest one.
  _CandidateEntity? _scoreNote(
    Float64List spectrum,
    int note,
    double binHz,
    int count,
  ) {
    final f0 = 440 * math.pow(2, (note - 69) / 12).toDouble();

    final nyquist = binHz * spectrum.length;

    final partials = <PartialRecord>[];

    var salience = 0.0;

    var weighted = 0.0;

    var weights = 0.0;

    for (var harmonic = 1; harmonic <= count; harmonic++) {
      final centre = harmonic * f0;

      if (centre * _halfSemitone >= nyquist) {
        break;
      }

      var lo = (centre / _halfSemitone / binHz).ceil();

      var hi = (centre * _halfSemitone / binHz).floor();

      if (lo > hi) {
        lo = hi = (centre / binHz).round();
      }

      lo = math.max(1, lo);
      hi = math.min(spectrum.length - 2, hi);

      var peak = lo;

      for (var bin = lo + 1; bin <= hi; bin++) {
        if (spectrum[bin] > spectrum[peak]) {
          peak = bin;
        }
      }

      final amplitude = spectrum[peak];
      final weight = (f0 + _alpha) / (harmonic * f0 + _beta);

      salience += weight * amplitude;
      partials.add(PartialRecord(bin: peak, amplitude: amplitude));

      if (amplitude > 0) {
        weighted +=
            weight * amplitude * _refineBin(spectrum, peak) * binHz / harmonic;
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

    return _CandidateEntity(note, frequency, salience, partials);
  }

  /// Whether the note's first partial stands out enough, in the spectrum as
  /// heard (before other notes were taken out of it).
  bool _hasFundamental(
    Float64List spectrum,
    _CandidateEntity candidate,
    double share,
  ) {
    if (share <= 0) {
      return true;
    }

    var strongest = 0.0;

    for (final partial in candidate.partials) {
      strongest = math.max(strongest, math.sqrt(spectrum[partial.bin]));
    }

    final fundamental = math.sqrt(spectrum[candidate.partials.first.bin]);

    return strongest > 0 && fundamental >= share * strongest;
  }

  /// The bin of a peak, between bins, by a parabola through it and its
  /// neighbours.
  double _refineBin(Float64List spectrum, int peakBin) {
    final previousValue = spectrum[peakBin - 1];

    final peakValue = spectrum[peakBin];

    final nextValue = spectrum[peakBin + 1];
    final denominator = previousValue - 2 * peakValue + nextValue;

    if (denominator == 0 ||
        peakValue < previousValue ||
        peakValue < nextValue) {
      return peakBin.toDouble();
    }

    return peakBin + 0.5 * (previousValue - nextValue) / denominator;
  }

  /// Takes each partial out down to a smooth envelope of its own and its
  /// neighbours' level: a partial standing above them is shared with another
  /// note, which keeps the rest. The main lobe of a Hann window, zero padded
  /// twice, is 4 bins each way.
  void _takeOut(Float64List spectrum, List<PartialRecord> partials) {
    for (var harmonic = 0; harmonic < partials.length; harmonic++) {
      final bin = partials[harmonic].bin;

      final amplitude = partials[harmonic].amplitude;

      if (amplitude <= 0) {
        continue;
      }

      var sum = amplitude;

      var levelCount = 1;

      if (harmonic > 0) {
        sum += partials[harmonic - 1].amplitude;

        levelCount++;
      }

      if (harmonic + 1 < partials.length) {
        sum += partials[harmonic + 1].amplitude;
        levelCount++;
      }

      final smooth = math.min(amplitude, sum / levelCount);
      final keep = math.max(0.0, 1 - smooth / amplitude);

      for (var nearBin = bin - 4; nearBin <= bin + 4; nearBin++) {
        if (nearBin >= 0 && nearBin < spectrum.length) {
          spectrum[nearBin] *= keep;
        }
      }
    }
  }

  static double _noteOf(double frequency) =>
      69 + 12 * math.log(frequency / 440) / math.ln2;
}

class _CandidateEntity {
  const _CandidateEntity(
    this.note,
    this.frequency,
    this.salience,
    this.partials,
  );

  final int note;
  final double frequency;
  final double salience;
  final List<PartialRecord> partials;
}
