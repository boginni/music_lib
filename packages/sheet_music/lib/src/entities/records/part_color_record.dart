import 'dart:ui';

final class PartColorRecord {
  const PartColorRecord({
    required this.seed,
    required this.index,
    required this.brightness,
  });

  final int seed;
  final int index;
  final Brightness brightness;

  @override
  bool operator ==(Object other) =>
      other is PartColorRecord &&
      other.seed == seed &&
      other.index == index &&
      other.brightness == brightness;

  @override
  int get hashCode => Object.hash(seed, index, brightness);
}
