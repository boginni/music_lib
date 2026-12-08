class SynthInstrumentEntity {
  const SynthInstrumentEntity({
    required this.program,
    required this.name,
    this.bank = 0,
    this.percussion = false,
  });

  // The General MIDI program (0..127), or the kit number for a drum kit.
  final int program;
  final String name;

  // The SoundFont bank: 0 for General MIDI, variations above, 128 on for
  // drum kits. Synths that render parts only offer banks 0 and 128.
  final int bank;

  // A drum kit: its notes are General MIDI drum keys.
  final bool percussion;

  // The instruments that can play a part: drum kits for drums, the rest
  // otherwise.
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
