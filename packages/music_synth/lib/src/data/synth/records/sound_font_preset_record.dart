final class SoundFontPresetRecord {
  const SoundFontPresetRecord({
    required this.program,
    required this.name,
    required this.isPercussion,
  });

  final int program;
  final String name;
  final bool isPercussion;
}
