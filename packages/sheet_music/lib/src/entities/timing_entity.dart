class TimingEntity {
  final double bpm;
  final int beatsPerBar;
  final double lead;

  final bool steady;

  const TimingEntity({
    required this.bpm,
    required this.beatsPerBar,
    required this.lead,
    required this.steady,
  });

  double get barSeconds => beatsPerBar * 60 / bpm;

  double secondsAt(double quarters) => quarters * 60 / bpm - lead;

  double quartersAt(double seconds) => (seconds + lead) * bpm / 60;

  int barAt(double seconds) => ((seconds + lead) / barSeconds).floor() + 1;

  double barStart(int bar) => secondsAt((bar - 1) * beatsPerBar.toDouble());

  double barStartFrom(double seconds, int barCount) =>
      barStart(barAt(seconds + _onTheLine) + barCount);

  static const _onTheLine = 0.05;

  int bpmAt(double speed) => (bpm * speed).round();

  double speedFor(int target) => target == bpm.round() ? 1 : target / bpm;
}
