import 'dart:isolate';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';

import '../../domain/entities/pcm_format.dart';
import '../../domain/entities/synth_song_entity.dart';
import 'song_events.dart';
import 'song_renderer.dart';
import 'soundfont_renderer.dart';
import 'soundfont_worker_request.dart';

// The isolate that owns the parsed SoundFont and the songs open on it.
class SoundFontWorker {
  const SoundFontWorker(this._isolate, this._requests, this.presets);

  final Isolate _isolate;
  final SendPort _requests;
  final List<(int, String, bool)> presets;

  static Future<SoundFontWorker> spawn(ByteData soundFont) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_main, (
      ready.sendPort,
      TransferableTypedData.fromList([Uint8List.sublistView(soundFont)]),
    ));
    final answer = await ready.first;
    ready.close();
    if (answer case (
      final SendPort requests,
      final List<(int, String, bool)> presets,
    )) {
      return SoundFontWorker(isolate, requests, presets);
    }
    throw StateError('$answer');
  }

  Future<Int16List> synthesize(
    Float64List notes,
    int program, {
    required bool percussion,
  }) => _pcm(
    (reply) => SynthesizeRequest(
      reply,
      TransferableTypedData.fromList([notes]),
      program,
      percussion: percussion,
    ),
  );

  Future<(int, int)> openMidi(Uint8List bytes) => _opened(
    (reply) => OpenMidiRequest(reply, TransferableTypedData.fromList([bytes])),
  );

  Future<(int, int)> openSong(SynthSongEntity song) =>
      _opened((reply) => OpenSongRequest(reply, song));

  Future<Int16List> render(int song, int from, int to) =>
      _pcm((reply) => RenderSongRequest(reply, song, from, to));

  void kill() => _isolate.kill();

  void close(int song) => _requests.send(CloseSongRequest(song));

  Future<(int, int)> _opened(
    SoundFontWorkerRequest Function(SendPort reply) request,
  ) async => switch (await _ask(request)) {
    final (int, int) opened => opened,
    final error => throw StateError('$error'),
  };

  Future<Int16List> _pcm(
    SoundFontWorkerRequest Function(SendPort reply) request,
  ) async => switch (await _ask(request)) {
    final TransferableTypedData pcm => pcm.materialize().asInt16List(),
    final error => throw StateError('$error'),
  };

  Future<Object?> _ask(
    SoundFontWorkerRequest Function(SendPort reply) request,
  ) async {
    final reply = ReceivePort();
    _requests.send(request(reply.sendPort));
    final answer = await reply.first;
    reply.close();
    return answer;
  }

  static void _main((SendPort, TransferableTypedData) args) {
    final (ready, bytes) = args;
    const sampleRate = PcmFormat.sampleRate;
    final SoundFont soundFont;
    final SoundFontRenderer renderer;
    try {
      soundFont = SoundFont.fromByteData(bytes.materialize().asByteData());
      renderer = SoundFontRenderer(soundFont, sampleRate: sampleRate);
    } catch (e) {
      ready.send('Could not read the SoundFont: $e');
      return;
    }
    final songs = <int, SongRenderer>{};
    var opened = 0;
    (int, int) open(SongRenderer song) {
      songs[++opened] = song;
      return (opened, song.frames);
    }

    final requests = ReceivePort();
    ready.send((requests.sendPort, renderer.presets));
    requests.listen((message) {
      final request = message as SoundFontWorkerRequest;
      Object answer() => switch (request) {
        SynthesizeRequest() => TransferableTypedData.fromList([
          renderer.render(
            request.notes.materialize().asFloat64List(),
            request.program,
            percussion: request.percussion,
          ),
        ]),
        OpenMidiRequest() => open(
          SongRenderer(
            soundFont,
            SongEvents.ofMidi(
              request.bytes.materialize().asUint8List(),
              sampleRate: sampleRate,
            ),
            sampleRate: sampleRate,
          ),
        ),
        OpenSongRequest() => open(
          SongRenderer(
            soundFont,
            SongEvents.ofSong(request.song, sampleRate: sampleRate),
            sampleRate: sampleRate,
          ),
        ),
        RenderSongRequest() => TransferableTypedData.fromList([
          (songs[request.song] ?? (throw StateError('The song is closed')))
              .render(request.from, request.to),
        ]),
        CloseSongRequest() => songs.remove(request.song) != null,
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
