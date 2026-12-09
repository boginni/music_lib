class SynthInstrumentEntity {
  const SynthInstrumentEntity({
    required this.program,
    required this.name,
    this.bank = 0,
    this.percussion = false,
  });

  final int program;
  final String name;

  final int bank;

  final bool percussion;

  static List<SynthInstrumentEntity> offeredFor(
    List<SynthInstrumentEntity> instruments, {
    required bool percussion,
  }) => [
    for (final i in instruments)
      if (i.percussion == percussion) i,
  ];

  @override
  bool operator ==(Object other) =>
      other is SynthInstrumentEntity &&
      other.program == program &&
      other.name == name &&
      other.bank == bank &&
      other.percussion == percussion;

  @override
  int get hashCode => Object.hash(program, name, bank, percussion);
}
