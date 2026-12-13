import 'dart:async';

import 'package:flutter_soloud/flutter_soloud.dart';

import '../domain/contracts/media_engine.dart';
import '../domain/contracts/media_playback.dart';
import '../domain/entities/media_entity.dart';

class RecordingMediaEngine implements MediaEngine {
  const RecordingMediaEngine(this.soloud);

  static const extensions = ['mp3', 'wav', 'flac', 'ogg', 'opus'];

  final SoLoud soloud;

  @override
  bool supports(MediaEntity media) => extensions.contains(media.extension);

  @override
  Future<MediaPlayback> open(MediaEntity media) async {
    if (!soloud.isInitialized) {
      await soloud.init();
    }

    final source = await soloud.loadFile(media.path, mode: LoadMode.disk);

    return _RecordingPlayback(soloud, source, soloud.getLength(source));
  }
}

class _RecordingPlayback implements MediaPlayback {
  _RecordingPlayback(this._soloud, this._source, this.length);

  static const _tick = Duration(milliseconds: 50);

  final SoLoud _soloud;
  final AudioSource _source;

  @override
  final Duration length;

  SoundHandle? _handle;
  Timer? _timer;

  @override
  Future<void> play({
    required Duration from,
    required void Function(Duration position) onPosition,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
  }) async {
    stop();

    final handle = _soloud.play(_source, paused: true);

    _handle = handle;

    if (from > Duration.zero) {
      _soloud.seek(handle, from);
    }

    _soloud.setPause(handle, false);
    _timer = Timer.periodic(_tick, (_) {
      if (_soloud.isInitialized && _soloud.getIsValidVoiceHandle(handle)) {
        onPosition(_soloud.getPosition(handle));

        return;
      }

      stop();
      onEnd();
    });
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;

    final handle = _handle;

    _handle = null;

    if (handle != null && _soloud.isInitialized) {
      unawaited(_soloud.stop(handle));
    }
  }

  @override
  void close() {
    stop();

    if (_soloud.isInitialized) {
      unawaited(_soloud.disposeSource(_source));
    }
  }
}
