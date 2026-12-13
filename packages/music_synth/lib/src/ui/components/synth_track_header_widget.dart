import 'package:flutter/material.dart';
import '../entities/synth_mixer_texts_entity.dart';

class SynthTrackHeaderWidget extends StatelessWidget {
  const SynthTrackHeaderWidget({
    super.key,
    required this.trackId,
    required this.name,
    required this.texts,
    this.color,
    this.notes,
    this.shown,
    this.onShow,
  });

  final String trackId;
  final String name;
  final SynthMixerTextsEntity texts;
  final Color? color;
  final int? notes;
  final bool? shown;
  final ValueChanged<bool>? onShow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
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
        if (notes case final noteCount?)
          Text(
            texts.xNotes(noteCount),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (shown case final shown?)
          IconButton(
            key: ValueKey('eye-$trackId'),
            visualDensity: VisualDensity.compact,
            tooltip: shown ? texts.hideOnSheet : texts.showOnSheet,
            onPressed: () => onShow?.call(!shown),
            icon: Icon(
              shown ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            ),
          ),
      ],
    );
  }
}
