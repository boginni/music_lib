import 'package:flutter/material.dart';

import '../../domain/entities/mix_track_entity.dart';
import '../../domain/entities/synth_instrument_entity.dart';
import '../../domain/entities/track_source_enum.dart';
import '../entities/synth_mixer_texts_entity.dart';
import 'synth_instrument_dropdown_widget.dart';

class SynthTrackCardWidget extends StatelessWidget {
  const SynthTrackCardWidget({
    super.key,
    required this.track,
    required this.name,
    required this.instruments,
    required this.texts,
    required this.onSource,
    required this.onVolume,
    required this.onInstrument,
    this.color,
    this.notes,
    this.shown,
    this.onShow,
    this.action,
    this.instrumentPicker,
  });

  final MixTrackEntity track;
  final String name;
  final List<SynthInstrumentEntity> instruments;
  final SynthMixerTextsEntity texts;
  final ValueChanged<TrackSourceEnum> onSource;
  final ValueChanged<double> onVolume;
  final ValueChanged<int> onInstrument;
  final Color? color;
  final int? notes;
  final bool? shown;
  final ValueChanged<bool>? onShow;
  final Widget? action;

  // Shown instead of the instrument dropdown, for an app with its own way to
  // pick a sound (several SoundFonts, banks, families).
  final Widget? instrumentPicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasSynth = track.hasSynth;
    final offered = SynthInstrumentEntity.offeredFor(
      instruments,
      percussion: track.percussion,
    );
    final known = offered.any((i) => i.program == track.program);
    final on = track.isOn(shown: shown);
    final tint = color ?? scheme.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: on
            ? Color.alphaBlend(
                tint.withValues(alpha: 0.10),
                scheme.surfaceContainerHigh,
              )
            : scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: on ? tint.withValues(alpha: 0.7) : scheme.outlineVariant,
          width: on ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: on ? tint.withValues(alpha: 0.30) : Colors.transparent,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const .all(8),
        child: SizedBox(
          width: 290,
          child: Column(
            crossAxisAlignment: .start,
            spacing: 4,
            children: [
              Row(
                spacing: 6,
                children: [
                  if (color case final color?)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      name,
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (notes case final n?)
                    Text(
                      texts.xNotes(n),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (shown case final shown?)
                    IconButton(
                      key: ValueKey('eye-${track.id}'),
                      visualDensity: VisualDensity.compact,
                      tooltip: shown ? texts.hideOnSheet : texts.showOnSheet,
                      onPressed: () => onShow?.call(!shown),
                      icon: Icon(
                        shown
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                ],
              ),
              SegmentedButton<TrackSourceEnum>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(
                    value: TrackSourceEnum.off,
                    label: Text(texts.off),
                  ),
                  if (hasSynth)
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
                onSelectionChanged: (s) => onSource(s.first),
              ),
              ?action,
              if (hasSynth && instrumentPicker != null)
                instrumentPicker!
              else if (hasSynth)
                SynthInstrumentDropdownWidget(
                  offered: offered,
                  program: known ? track.program : null,
                  hint: texts.instrument,
                  enabled: !track.loading,
                  onChanged: (program) {
                    if (program != track.program) {
                      onInstrument(program);
                    }
                  },
                ),
              Row(
                children: [
                  const Icon(Icons.volume_up, size: 18),
                  Expanded(
                    child: Slider(value: track.volume, onChanged: onVolume),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
