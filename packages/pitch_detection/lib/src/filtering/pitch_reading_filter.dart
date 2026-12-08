import 'dart:collection';
import 'dart:math' as math;

import '../entities/pitch_filter_config_entity.dart';
import '../entities/pitch_reading_entity.dart';

// The pitch of each window once the readings around it are weighed (see
// PitchFilterConfigEntity); null when it has none. It keeps what it has
// heard so far: one filter per stream of windows.
class PitchReadingFilter {
  PitchReadingFilter({this.config = const PitchFilterConfigEntity()});

  final PitchFilterConfigEntity config;

  final Queue<double> _loudness = Queue();
  final Queue<double> _taken = Queue();
  double? _last;
  final List<double> _jump = [];

  double? next(PitchReadingEntity reading) {
    final frequency = reading.frequency;
    if (_gated(reading.rms) || frequency == null || frequency <= 0) {
      return _silence();
    }
    final cents = _cents(frequency);
    if (!_jumpTaken(cents)) {
      return null;
    }
    _last = cents;
    _taken.addLast(cents);
    while (_taken.length > math.max(1, config.median)) {
      _taken.removeFirst();
    }
    return _frequency(_middle());
  }

  void reset() {
    _loudness.clear();
    _silence();
  }

  double? _silence() {
    _taken.clear();
    _jump.clear();
    _last = null;
    return null;
  }

  bool _gated(double rms) {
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

  // Far from the last pitch, it waits for `jumpWindows` close to each other.
  bool _jumpTaken(double cents) {
    final last = _last;
    if (config.maxJumpCents <= 0 ||
        last == null ||
        (cents - last).abs() <= config.maxJumpCents) {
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

  double _middle() {
    final sorted = [..._taken]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  // Cents above A4: the median and the jumps are taken on a log scale.
  static double _cents(double frequency) =>
      1200 * math.log(frequency / 440) / math.ln2;

  static double _frequency(double cents) =>
      440 * math.pow(2, cents / 1200).toDouble();
}
