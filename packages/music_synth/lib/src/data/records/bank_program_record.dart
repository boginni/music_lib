final class BankProgramRecord {
  const BankProgramRecord({
    required this.bank,
    required this.program,
  });

  final int bank;
  final int program;

  @override
  bool operator ==(Object other) =>
      other is BankProgramRecord &&
      other.bank == bank &&
      other.program == program;

  @override
  int get hashCode => Object.hash(bank, program);
}
