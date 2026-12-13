import 'dart:isolate';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';

import '../../domain/entities/pcm_format.dart';
import '../../domain/entities/synth_song_entity.dart';
import 'song_event_format.dart';
import 'song_renderer.dart';
import 'soundfont_renderer.dart';
import 'soundfont_worker_request.dart';
import '../records/sound_font_isolate_record.dart';
import 'records/opened_song_record.dart';
import 'records/sound_font_preset_record.dart';
import 'records/worker_ready_record.dart';

/// The isolate that owns the parsed SoundFont and the songs open on it.
class SoundFontWorker {
  const SoundFontWorker(this._isolate, this._requests, this.presets);

  final Isolate _isolate;
  final SendPort _requests;
  final List<SoundFontPresetRecord> presets;

  static Future<SoundFontWorker> spawn(ByteData soundFont) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(
      _runWorker,
      SoundFontIsolateRecord(
        replies: ready.sendPort,
        bytes: TransferableTypedData.fromList([
          Uint8List.sublistView(soundFont),
        ]),
      ),
    );

    final answer = await ready.first;

    ready.close();

    if (answer is WorkerReadyRecord) {
      return SoundFontWorker(isolate, answer.requests, answer.presets);
    }

    throw StateError('$answer');
  }

  Future<Int16List> synthesize(
    Float64List notes,
    int program, {
    required bool percussion,
  }) => _askForPcm(
    (reply) => SynthesizeWorkerParams(
      reply,
      TransferableTypedData.fromList([notes]),
      program,
      percussion: percussion,
    ),
  );

  Future<OpenedSongRecord> openMidi(Uint8List bytes) => _askForSong(
    (reply) =>
        OpenMidiWorkerParams(reply, TransferableTypedData.fromList([bytes])),
  );

  Future<OpenedSongRecord> openSong(SynthSongEntity song) =>
      _askForSong((reply) => OpenSongWorkerParams(reply, song));

  Future<Int16List> render(int song, int startFrame, int endFrame) =>
      _askForPcm(
        (reply) => RenderSongWorkerParams(reply, song, startFrame, endFrame),
      );

  void kill() => _isolate.kill();

  void close(int song) => _requests.send(CloseSongWorkerParams(song));

  Future<OpenedSongRecord> _askForSong(
    SoundFontWorkerParams Function(SendPort reply) request,
  ) async => switch (await _askWorker(request)) {
    final OpenedSongRecord openedSong => openedSong,
    final error => throw StateError('$error'),
  };

  Future<Int16List> _askForPcm(
    SoundFontWorkerParams Function(SendPort reply) request,
  ) async => switch (await _askWorker(request)) {
    final TransferableTypedData pcm => pcm.materialize().asInt16List(),
    final error => throw StateError('$error'),
  };

  Future<Object?> _askWorker(
    SoundFontWorkerParams Function(SendPort reply) request,
  ) async {
    final reply = ReceivePort();

    _requests.send(request(reply.sendPort));
    final answer = await reply.first;

    reply.close();

    return answer;
  }

  static void _runWorker(SoundFontIsolateRecord start) {
    final ready = start.replies;

    const sampleRate = pcmSampleRate;

    final SoundFont soundFont;

    final SoundFontRenderer renderer;

    try {
      soundFont = SoundFont.fromByteData(
        start.bytes.materialize().asByteData(),
      );

      renderer = SoundFontRenderer(soundFont, sampleRate: sampleRate);
    } catch (e) {
      ready.send('Could not read the SoundFont: $e');

      return;
    }

    final songs = <int, SongRenderer>{};
    var openedCount = 0;

    OpenedSongRecord open(SongRenderer song) {
      songs[++openedCount] = song;

      return OpenedSongRecord(song: openedCount, frames: song.frames);
    }

    final requests = ReceivePort();

    ready.send(
      WorkerReadyRecord(requests: requests.sendPort, presets: renderer.presets),
    );

    requests.listen((message) {
      final request = message as SoundFontWorkerParams;

      Object answer() => switch (request) {
        SynthesizeWorkerParams() => TransferableTypedData.fromList([
          renderer.render(
            request.notes.materialize().asFloat64List(),
            request.program,
            percussion: request.percussion,
          ),
        ]),
        OpenMidiWorkerParams() => open(
          SongRenderer(
            soundFont,
            const SongEventFormat().ofMidi(
              request.bytes.materialize().asUint8List(),
              sampleRate: sampleRate,
            ),
            sampleRate: sampleRate,
          ),
        ),
        OpenSongWorkerParams() => open(
          SongRenderer(
            soundFont,
            const SongEventFormat().ofSong(
              request.song,
              sampleRate: sampleRate,
            ),
            sampleRate: sampleRate,
          ),
        ),
        RenderSongWorkerParams() => TransferableTypedData.fromList([
          (songs[request.song] ?? (throw StateError('The song is closed')))
              .render(request.from, request.to),
        ]),
        CloseSongWorkerParams() => songs.remove(request.song) != null,
      };

      try {
        final result = answer();

        request.reply?.send(result);
      } catch (e) {
        request.reply?.send('$e');
      }
    });
  }
}
