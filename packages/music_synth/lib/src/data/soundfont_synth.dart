import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';

import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_instrument_entity.dart';
import '../domain/entities/synthesize_params_entity.dart';
import 'synth/soundfont_renderer.dart';
import '../domain/contracts/synth.dart';

// Parsing the SoundFont takes seconds and it is large, so one worker isolate
// loads it once, on first use, and renders every part: keep one instance per
// app. The app supplies the SoundFont's bytes (an asset, a file).
class SoundFontSynth implements Synth {
  SoundFontSynth({required this.loadSoundFont});

  final Future<ByteData> Function() loadSoundFont;

  Future<_Worker>? _worker;

  @override
  Future<List<SynthInstrumentEntity>> instruments() async {
    final worker = await (_worker ??= _start());
    return [
      for (final (program, name, percussion) in worker.presets)
        SynthInstrumentEntity(
          program: program,
          name: name,
          percussion: percussion,
        ),
    ];
  }

  @override
  Future<Int16List> synthesize(SynthesizeParamsEntity params) async {
    final worker = await (_worker ??= _start());
    final reply = ReceivePort();
    worker.requests.send((
      TransferableTypedData.fromList([params.notes]),
      params.program,
      params.percussion,
      reply.sendPort,
    ));
    final answer = await reply.first;
    reply.close();
    if (answer is TransferableTypedData) {
      return answer.materialize().asInt16List();
    }
    throw StateError('$answer');
  }

  Future<_Worker> _start() async {
    try {
      final data = await loadSoundFont();
      final ready = ReceivePort();
      await Isolate.spawn(_main, (
        ready.sendPort,
        TransferableTypedData.fromList([data.buffer.asUint8List()]),
      ));
      final answer = await ready.first;
      ready.close();
      if (answer case (
        final SendPort requests,
        final List<(int, String, bool)> p,
      )) {
        return _Worker(requests, p);
      }
      throw StateError('$answer');
    } catch (_) {
      _worker = null;
      rethrow;
    }
  }

  static void _main((SendPort, TransferableTypedData) args) {
    final (ready, bytes) = args;
    final SoundFontRenderer renderer;
    try {
      renderer = SoundFontRenderer(
        SoundFont.fromByteData(bytes.materialize().asByteData()),
        sampleRate: PcmFormat.sampleRate,
      );
    } catch (e) {
      ready.send('Could not read the SoundFont: $e');
      return;
    }
    final requests = ReceivePort();
    ready.send((requests.sendPort, renderer.presets));
    requests.listen((message) {
      final (
        TransferableTypedData notes,
        int program,
        bool percussion,
        SendPort reply,
      ) = message as (TransferableTypedData, int, bool, SendPort);
      try {
        final pcm = renderer.render(
          notes.materialize().asFloat64List(),
          program,
          percussion: percussion,
        );
        reply.send(TransferableTypedData.fromList([pcm]));
      } catch (e) {
        reply.send('$e');
      }
    });
  }
}

class _Worker {
  const _Worker(this.requests, this.presets);

  final SendPort requests;
  final List<(int, String, bool)> presets;
}
