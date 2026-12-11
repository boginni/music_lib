import 'package:flutter/material.dart';

import '../entities/transport_jump_entity.dart';
import '../entities/transport_texts_entity.dart';

class TransportWidget extends StatelessWidget {
  const TransportWidget({
    super.key,
    required this.playing,
    required this.enabled,
    required this.back,
    required this.forward,
    required this.texts,
    required this.onTogglePlay,
    required this.onStop,
  });

  final bool playing;
  final bool enabled;
  final TransportJumpEntity back;
  final TransportJumpEntity forward;
  final TransportTextsEntity texts;
  final VoidCallback onTogglePlay;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const ValueKey('transport-back'),
          tooltip: back.tooltip,
          onPressed: enabled ? back.onPressed : null,
          icon: Icon(back.icon),
        ),
        IconButton.filled(
          iconSize: 32,
          tooltip: playing ? texts.pause : texts.play,
          onPressed: enabled ? onTogglePlay : null,
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
        ),
        IconButton(
          tooltip: texts.stop,
          onPressed: enabled ? onStop : null,
          icon: const Icon(Icons.stop),
        ),
        IconButton(
          key: const ValueKey('transport-forward'),
          tooltip: forward.tooltip,
          onPressed: enabled ? forward.onPressed : null,
          icon: Icon(forward.icon),
        ),
      ],
    );
  }
}
