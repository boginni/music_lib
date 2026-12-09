import 'package:flutter/foundation.dart';

class CollapseEntity {
  const CollapseEntity({
    required this.bands,
    required this.fade,
    required this.shrink,
  });

  final List<(double, double)> bands;

  final double fade;
  final double shrink;

  double get gone => shrink * bands.fold(0.0, (sum, b) => sum + b.$2 - b.$1);

  @override
  bool operator ==(Object other) =>
      other is CollapseEntity &&
      other.fade == fade &&
      other.shrink == shrink &&
      listEquals(other.bands, bands);

  @override
  int get hashCode => Object.hash(fade, shrink, bands.length);
}
