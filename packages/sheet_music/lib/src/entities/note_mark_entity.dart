class NoteMarkEntity {
  const NoteMarkEntity({
    required this.staff,
    required this.element,
    this.fade = 0,
    this.glow = 0,
    this.pop = 1,
  });

  final int staff;
  final int element;

  final double fade;

  final double glow;

  final double pop;

  @override
  bool operator ==(Object other) =>
      other is NoteMarkEntity &&
      other.staff == staff &&
      other.element == element &&
      other.fade == fade &&
      other.glow == glow &&
      other.pop == pop;

  @override
  int get hashCode => Object.hash(staff, element, fade, glow, pop);
}
