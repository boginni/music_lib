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
    required this.instruments,
    required this.texts,
    this.sound,
    this.onSound,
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
    this.instrumentPickers = const {},
  });

  final List<MixTrackEntity> tracks;

  /// The sound of the whole mix, and its switch above the tracks; without
  /// it, each track's sound is its own (see [instrumentPickers]).
  final SynthSoundEnum? sound;
  final List<SynthInstrumentEntity> instruments;
  final SynthMixerTextsEntity texts;
  final ValueChanged<SynthSoundEnum>? onSound;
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

  /// A track's own sound menu, in place of the General MIDI dropdown.
  final Map<String, Widget> instrumentPickers;

  @override
  Widget build(BuildContext context) {
    final sound = this.sound;
    final onSound = this.onSound;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        if (sound != null && onSound != null) ...[
          Text(texts.instrumentSounds),
          SynthSoundSelectorWidget(
            sound: sound,
            texts: texts,
            onSound: onSound,
          ),
        ],
        ...options,
        for (final track in tracks)
          SynthTrackCardWidget(
            key: ValueKey('strip-${track.id}'),
            track: track,
            name: names[track.id] ?? track.name,
            instruments: instruments,
            texts: texts,
            color: colors[track.id],
            notes: notes[track.id],
            shown: shown[track.id],
            onShow: (value) => onShow?.call(track.id, value),
            action: actions[track.id],
            instrumentPicker: instrumentPickers[track.id],
            onSource: (source) => onSource(track.id, source),
            onVolume: (volume) => onVolume(track.id, volume),
            onInstrument: (program) => onInstrument(track.id, program),
          ),
      ],
    );
  }
}
