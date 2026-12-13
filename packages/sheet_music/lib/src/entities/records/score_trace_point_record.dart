final class ScoreTracePointRecord {
  const ScoreTracePointRecord({
    required this.quarters,
    required this.cents,
  });

  final double quarters;
  final double cents;

  @override
  bool operator ==(Object other) =>
      other is ScoreTracePointRecord &&
      other.quarters == quarters &&
      other.cents == cents;

  @override
  int get hashCode => Object.hash(quarters, cents);
}
