import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/contracts/song_rendering.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/playback_params_entity.dart';
import 'pcm_player.dart';
import 'records/song_piece_record.dart';

/// Plays a song while it is still being rendered, a few seconds ahead.
class SongPlayer {
  SongPlayer(this.player);

  final PcmPlayer player;

  int _run = 0;

  Future<void> play(
    SongRendering song, {
    required void Function(int frame) onFrame,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
    int from = 0,
  }) async {
    stop();

    final run = _run;

    void failed(Object error, StackTrace stack) {
      if (run == _run) {
        stop();

        onError(error, stack);
      }
    }

    final ahead = _ReadAhead(song, from, failed);

    await ahead.start();

    if (run != _run) {
      return;
    }

    await player.play(
      PlaybackParamsEntity(
        fromFrame: from,
        endFrame: () => song.frames,
        render: ahead.take,
        onFrame: onFrame,
        onEnd: onEnd,
      ),
    );
  }

  void stop() {
    _run++;
    player.stop();
  }
}

class _ReadAhead {
  _ReadAhead(this.song, this.from, this.onError);

  static const _rate = pcmSampleRate;
  static const _first = _rate ~/ 4;
  static const _piece = _rate ~/ 2;
  static const _ahead = _rate * 3;

  final SongRendering song;
  final int from;
  final void Function(Object error, StackTrace stack) onError;

  final _pieces = <SongPieceRecord>[];
  late int _rendered = from;
  bool _rendering = false;

  Future<void> start() => _renderNext(_first);

  /// What isn't ready in time is silent; what comes after stays in its place.
  Int16List take(int startFrame, int endFrame) {
    final samples = Int16List((endFrame - startFrame) * 2);

    _pieces.removeWhere((p) => p.start + p.pcm.length ~/ 2 <= startFrame);

    for (final piece in _pieces) {
      final start = piece.start;
      final pcm = piece.pcm;
      final copyStart = math.max(startFrame, start);
      final copyEnd = math.min(endFrame, start + pcm.length ~/ 2);

      if (copyStart < copyEnd) {
        samples.setRange(
          (copyStart - startFrame) * 2,
          (copyEnd - startFrame) * 2,
          pcm,
          (copyStart - start) * 2,
        );
      }
    }

    if (!_rendering && _rendered < math.min(song.frames, endFrame + _ahead)) {
      unawaited(_renderNext(_piece).catchError(onError));
    }

    return samples;
  }

  Future<void> _renderNext(int frames) async {
    final start = _rendered;
    final end = math.min(song.frames, start + frames);

    if (end <= start) {
      return;
    }

    _rendering = true;

    try {
      _pieces.add(
        SongPieceRecord(start: start, pcm: await song.render(start, end)),
      );

      _rendered = end;
    } finally {
      _rendering = false;
    }
  }
}
