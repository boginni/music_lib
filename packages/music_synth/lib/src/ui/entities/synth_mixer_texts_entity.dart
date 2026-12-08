class SynthMixerTextsEntity {
  const SynthMixerTextsEntity({
    required this.instrumentSounds,
    required this.soundFont,
    required this.soundFontTooltip,
    required this.simpleSynth,
    required this.simpleSynthTooltip,
    required this.off,
    required this.synth,
    required this.synthTooltip,
    required this.original,
    required this.originalTooltip,
    required this.instrument,
    required this.hideOnSheet,
    required this.showOnSheet,
    required this.xNotes,
  });

  final String instrumentSounds;
  final String soundFont;
  final String soundFontTooltip;
  final String simpleSynth;
  final String simpleSynthTooltip;
  final String off;
  final String synth;
  final String synthTooltip;
  final String original;
  final String originalTooltip;
  final String instrument;
  final String hideOnSheet;
  final String showOnSheet;
  final String Function(int notes) xNotes;
}
