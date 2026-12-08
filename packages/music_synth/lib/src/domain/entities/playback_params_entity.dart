import 'dart:typed_data';

class PlaybackParamsEntity {
  const PlaybackParamsEntity({
    required this.fromFrame,
    required this.endFrame,
    required this.render,
    required this.onFrame,
    required this.onEnd,
  });

  final int fromFrame;

  // Read on every tick, so the end can move while playing.
  final int Function() endFrame;

  // The PCM of frames from..to, asked for a little ahead of what is heard.
  final Int16List Function(int from, int to) render;

  final void Function(int frame) onFrame;
  final void Function() onEnd;
}
