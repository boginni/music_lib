sealed class ScrollTargetEntity {
  const ScrollTargetEntity();

  factory ScrollTargetEntity.system(int index) = ScrollToSystemEntity;

  factory ScrollTargetEntity.sideways(double offset) = ScrollSidewaysEntity;
}

final class ScrollToSystemEntity extends ScrollTargetEntity {
  const ScrollToSystemEntity(this.index);

  final int index;
}

final class ScrollSidewaysEntity extends ScrollTargetEntity {
  const ScrollSidewaysEntity(this.offset);

  final double offset;
}

class SidewaysViewportEntity {
  const SidewaysViewportEntity({
    required this.offset,
    required this.extent,
    required this.maxOffset,
    required this.moving,
  });

  final double offset;
  final double extent;
  final double maxOffset;
  final bool moving;
}
