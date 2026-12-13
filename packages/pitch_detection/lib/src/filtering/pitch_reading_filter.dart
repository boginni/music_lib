import 'dart:collection';
import 'dart:math' as math;

import '../entities/pitch_filter_config_entity.dart';
import '../entities/pitch_reading_entity.dart';

class PitchReadingFilter {
  PitchReadingFilter({this.config = const PitchFilterConfigEntity()});

  final PitchFilterConfigEntity config;

  final Queue<double> _loudness = Queue();
  final Queue<double> _taken = Queue();
  double? _last;
  final List<double> _jump = [];

  double? next(PitchReadingEntity reading) {
    final frequency = reading.frequency;

    if (_isGated(reading.rms) || frequency == null || frequency <= 0) {
      return _readSilence();
    }

    final cents = _centsOf(frequency);

    if (!_jumpTaken(cents)) {
      return null;
    }

    _last = cents;

    _taken.addLast(cents);

    while (_taken.length > math.max(1, config.median)) {
      _taken.removeFirst();
    }

    return _frequencyOf(_medianPitch());
  }

  void reset() {
    _loudness.clear();
    _readSilence();
  }

  double? _readSilence() {
    _taken.clear();
    _jump.clear();
    _last = null;

    return null;
  }

  bool _isGated(double rms) {
    _loudness.addLast(rms);

    while (_loudness.length > math.max(1, config.gateWindows)) {
      _loudness.removeFirst();
    }

    if (config.gateDecibels <= 0) {
      return false;
    }

    if (rms <= 0) {
      return true;
    }

    final loudest = _loudness.reduce(math.max);

    return 20 * math.log(loudest / rms) / math.ln10 > config.gateDecibels;
  }

  bool _jumpTaken(double cents) {
    final lastReading = _last;

    if (config.maxJumpCents <= 0 ||
        lastReading == null ||
        (cents - lastReading).abs() <= config.maxJumpCents) {
      _jump.clear();

      return true;
    }

    if (_jump.isNotEmpty && (cents - _jump.last).abs() > config.maxJumpCents) {
      _jump.clear();
    }

    _jump.add(cents);

    if (_jump.length < math.max(1, config.jumpWindows)) {
      return false;
    }

    _jump.clear();
    _taken.clear();

    return true;
  }

  double _medianPitch() {
    final sorted = [..._taken]..sort();
    final mid = sorted.length ~/ 2;

    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  static double _centsOf(double frequency) =>
      1200 * math.log(frequency / 440) / math.ln2;

  static double _frequencyOf(double cents) =>
      440 * math.pow(2, cents / 1200).toDouble();
}
