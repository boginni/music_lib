import 'package:flutter/material.dart';

import '../entities/media_preview_texts_entity.dart';

class MediaPlayButtonComponent extends StatelessWidget {
  const MediaPlayButtonComponent({
    super.key,
    required this.playing,
    required this.loading,
    required this.failed,
    required this.texts,
    required this.onPressed,
  });

  final bool playing;
  final bool loading;
  final bool failed;
  final MediaPreviewTextsEntity texts;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      tooltip: failed
          ? texts.couldNotPlay
          : playing
          ? texts.pause
          : texts.play,
      color: failed ? Theme.of(context).colorScheme.error : null,
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              failed
                  ? Icons.error_outline
                  : playing
                  ? Icons.pause
                  : Icons.play_arrow,
            ),
    );
  }
}
