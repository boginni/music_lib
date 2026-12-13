import 'package:flutter/material.dart';
import '../../domain/entities/mix_track_entity.dart';
import '../../domain/entities/track_source_enum.dart';
import '../entities/synth_mixer_texts_entity.dart';

class TrackSourceField extends StatelessWidget {
  const TrackSourceField({
    super.key,
    required this.track,
    required this.texts,
    required this.onChanged,
  });

  final MixTrackEntity track;
  final SynthMixerTextsEntity texts;
  final ValueChanged<TrackSourceEnum> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<TrackSourceEnum>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(
          value: TrackSourceEnum.off,
          label: Text(texts.off),
        ),
        if (track.hasSynth)
          ButtonSegment(
            value: TrackSourceEnum.synth,
            label: Text(texts.synth),
            tooltip: texts.synthTooltip,
          ),
        if (track.originalUrl != null)
          ButtonSegment(
            value: TrackSourceEnum.original,
            label: Text(texts.original),
            tooltip: texts.originalTooltip,
          ),
      ],
      selected: {track.source},
      onSelectionChanged: (selected) => onChanged(selected.first),
    );
  }
}
