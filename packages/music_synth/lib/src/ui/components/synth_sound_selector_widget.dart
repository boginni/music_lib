import 'package:flutter/material.dart';

import '../../domain/entities/synth_sound_enum.dart';
import '../entities/synth_mixer_texts_entity.dart';

class SynthSoundSelectorWidget extends StatelessWidget {
  const SynthSoundSelectorWidget({
    super.key,
    required this.sound,
    required this.texts,
    required this.onSound,
  });

  final SynthSoundEnum sound;
  final SynthMixerTextsEntity texts;
  final ValueChanged<SynthSoundEnum> onSound;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<SynthSoundEnum>(
      key: const ValueKey('synth-sound'),
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: SynthSoundEnum.soundFont,
          label: Text(texts.soundFont),
          tooltip: texts.soundFontTooltip,
        ),
        ButtonSegment(
          value: SynthSoundEnum.simple,
          label: Text(texts.simpleSynth),
          tooltip: texts.simpleSynthTooltip,
        ),
      ],
      selected: {sound},
      onSelectionChanged: (s) => onSound(s.first),
    );
  }
}
