import 'dart:async';

import 'package:media_playback_components/media_playback_components.dart';

class FakeMediaEngine implements MediaEngine {
  FakeMediaEngine({this.extension = 'mid'});

  final String extension;
  final opened = <FakeMediaPlayback>[];
  Object? failure;
  Completer<void>? gate;

  @override
  bool supports(MediaEntity media) => media.extension == extension;

  @override
  Future<MediaPlayback> open(MediaEntity media) async {
    await gate?.future;
    if (failure case final failure?) {
      throw StateError('$failure');
    }
    final playback = FakeMediaPlayback();
    opened.add(playback);
    return playback;
  }
}

class FakeMediaPlayback implements MediaPlayback {
  final starts = <Duration>[];
  bool sounding = false;
  bool closed = false;
  late void Function(Duration) moveTo;
  late void Function() end;
  late void Function(Object, StackTrace) fail;

  @override
  Duration get length => const Duration(seconds: 10);

  @override
  Future<void> play({
    required Duration from,
    required void Function(Duration position) onPosition,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
  }) async {
    starts.add(from);
    sounding = true;
    moveTo = onPosition;
    end = onEnd;
    fail = onError;
  }

  @override
  void stop() => sounding = false;

  @override
  void close() {
    sounding = false;
    closed = true;
  }
}
