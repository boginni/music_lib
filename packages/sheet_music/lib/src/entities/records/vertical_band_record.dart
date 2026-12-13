final class VerticalBandRecord {
  const VerticalBandRecord({
    required this.top,
    required this.bottom,
  });

  final double top;
  final double bottom;

  @override
  bool operator ==(Object other) =>
      other is VerticalBandRecord && other.top == top && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);
}
