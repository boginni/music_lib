abstract interface class MediaPlayback {
  Duration get length;

  Future<void> play({
    required Duration from,
    required void Function(Duration position) onPosition,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
  });

  void stop();

  void close();
}
