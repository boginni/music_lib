import 'package:flutter/material.dart';

import '../../domain/entities/mix_track_entity.dart';
import '../../domain/entities/synth_instrument_entity.dart';
import '../../domain/entities/synth_sound_enum.dart';
import '../../domain/entities/track_source_enum.dart';
import '../entities/synth_mixer_texts_entity.dart';
import 'synth_sound_selector_widget.dart';
import 'synth_track_card_widget.dart';

class SynthMixerComponent extends StatelessWidget {
  const SynthMixerComponent({
    super.key,
    required this.tracks,
    required this.sound,
    required this.instruments,
    required this.texts,
    required this.onSound,
    required this.onSource,
    required this.onVolume,
    required this.onInstrument,
    this.names = const {},
    this.colors = const {},
    this.notes = const {},
    this.shown = const {},
    this.actions = const {},
    this.onShow,
    this.options = const [],
  });

  final List<MixTrackEntity> tracks;
  final SynthSoundEnum sound;
  final List<SynthInstrumentEntity> instruments;
  final SynthMixerTextsEntity texts;
  final ValueChanged<SynthSoundEnum> onSound;
  final void Function(String trackId, TrackSourceEnum source) onSource;
  final void Function(String trackId, double volume) onVolume;
  final void Function(String trackId, int program) onInstrument;
  final Map<String, String> names;
  final Map<String, Color> colors;
  final Map<String, int> notes;
  final Map<String, bool> shown;
  final Map<String, Widget> actions;
  final void Function(String trackId, bool shown)? onShow;
  final List<Widget> options;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(texts.instrumentSounds),
        SynthSoundSelectorWidget(sound: sound, texts: texts, onSound: onSound),
        ...options,
        for (final t in tracks)
          SynthTrackCardWidget(
            key: ValueKey('strip-${t.id}'),
            track: t,
            name: names[t.id] ?? t.name,
            instruments: instruments,
            texts: texts,
            color: colors[t.id],
            notes: notes[t.id],
            shown: shown[t.id],
            onShow: (value) => onShow?.call(t.id, value),
            action: actions[t.id],
            onSource: (source) => onSource(t.id, source),
            onVolume: (volume) => onVolume(t.id, volume),
            onInstrument: (program) => onInstrument(t.id, program),
          ),
      ],
    );
  }
}
