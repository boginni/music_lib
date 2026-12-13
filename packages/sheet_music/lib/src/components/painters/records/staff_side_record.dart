final class StaffSideRecord {
  const StaffSideRecord({
    required this.staff,
    required this.isBelow,
  });

  final int staff;
  final bool isBelow;

  @override
  bool operator ==(Object other) =>
      other is StaffSideRecord &&
      other.staff == staff &&
      other.isBelow == isBelow;

  @override
  int get hashCode => Object.hash(staff, isBelow);
}
