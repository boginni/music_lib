import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';

import '../domain/contracts/key_sampler.dart';
import '../domain/entities/key_sample_entity.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_instrument_entity.dart';
import '../domain/held_note_recorder.dart';

// Every preset of a SoundFont, every bank, recorded one key at a time.
// Parsing the file takes seconds, so one worker isolate parses it once, on
// first use: keep one instance per file, and dispose it for another file.
// The app supplies the SoundFont's bytes (an asset, a file).
class SoundFontKeySampler implements KeySampler {
  SoundFontKeySampler({required this.loadSoundFont});

  final Future<ByteData> Function() loadSoundFont;

  // Playback scales from this strike strength.
  static const _velocity = 100;

  Future<_Worker>? _worker;

  @override
  Future<List<SynthInstrumentEntity>> instruments() async =>
      (await (_worker ??= _start())).instruments;

  @override
  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  }) async {
    final worker = await (_worker ??= _start());
    final reply = ReceivePort();
    worker.requests.send((reply.sendPort, instrument, lowest, highest));
    final answer = await reply.first;
    reply.close();
    if (answer is String) {
      throw StateError(answer);
    }
    return answer as List<KeySampleEntity?>;
  }

  // Ends the worker; a later call starts it again.
  Future<void> dispose() async {
    final worker = _worker;
    _worker = null;
    try {
      (await worker)?.isolate.kill();
    } catch (_) {
      // It never started: nothing to end.
    }
  }

  Future<_Worker> _start() async {
    try {
      final data = await loadSoundFont();
      final replies = ReceivePort();
      final errors = ReceivePort();
      final isolate = await Isolate.spawn(
        _main,
        (
          replies.sendPort,
          TransferableTypedData.fromList([data.buffer.asUint8List()]),
        ),
        onError: errors.sendPort,
        debugName: 'soundfont keys',
      );
      final ready = Completer<_Worker>();
      errors.listen((error) {
        if (!ready.isCompleted) ready.completeError(StateError('$error'));
      });
      replies.listen((message) {
        if (ready.isCompleted) {
          return;
        }
        switch (message) {
          case (
            final SendPort requests,
            final List<SynthInstrumentEntity> instruments,
          ):
            ready.complete(_Worker(isolate, requests, instruments));
          case final String error:
            ready.completeError(StateError(error));
        }
      });
      try {
        return await ready.future;
      } catch (_) {
        isolate.kill();
        rethrow;
      } finally {
        replies.close();
        errors.close();
      }
    } catch (_) {
      _worker = null;
      rethrow;
    }
  }

  static void _main((SendPort, TransferableTypedData) args) {
    final (main, bytes) = args;
    final Synthesizer synth;
    try {
      synth = Synthesizer.loadByteData(
        bytes.materialize().asByteData(),
        // A live player adds its own effects.
        SynthesizerSettings(
          sampleRate: PcmFormat.sampleRate,
          maximumPolyphony: 16,
          enableReverbAndChorus: false,
        ),
      );
    } catch (e) {
      main.send('Could not read the SoundFont: $e');
      return;
    }

    final requests = ReceivePort();
    main.send((
      requests.sendPort,
      [
        for (final p in synth.soundFont.presets)
          SynthInstrumentEntity(
            program: p.patchNumber,
            name: p.name.trim(),
            bank: p.bankNumber,
            percussion: p.bankNumber >= 128,
          ),
      ],
    ));

    requests.listen((message) {
      final (
        SendPort reply,
        SynthInstrumentEntity instrument,
        int lowest,
        int highest,
      ) = message as (SendPort, SynthInstrumentEntity, int, int);
      try {
        reply.send(_record(synth, instrument, lowest, highest));
      } catch (e) {
        reply.send('Could not render ${instrument.name}: $e');
      }
    });
  }

  static List<KeySampleEntity?> _record(
    Synthesizer synth,
    SynthInstrumentEntity instrument,
    int lowest,
    int highest,
  ) {
    // Drum kits only play on the General MIDI percussion channel, which
    // counts its banks from 128.
    final channel = instrument.percussion ? Synthesizer.percussionChannel : 0;
    final bank = instrument.percussion
        ? instrument.bank - 128
        : instrument.bank;

    final recordings = <KeySampleEntity?>[];
    for (var key = lowest; key <= highest; key++) {
      synth.reset();
      synth.processMidiMessage(
        channel: channel,
        command: 0xB0, // control change
        data1: 0x00, // bank select
        data2: bank,
      );
      synth.processMidiMessage(
        channel: channel,
        command: 0xC0, // program change
        data1: instrument.program,
        data2: 0,
      );
      synth.noteOn(channel: channel, key: key, velocity: _velocity);

      final height = (key - lowest) / math.max(1, highest - lowest);
      var left = Float32List(0);
      var right = Float32List(0);
      recordings.add(
        HeldNoteRecorder.record(
          (chunk) {
            if (left.length != chunk.length) {
              left = Float32List(chunk.length);
              right = Float32List(chunk.length);
            }
            synth.render(left, right);
            for (var i = 0; i < chunk.length; i++) {
              chunk[i] = (left[i] + right[i]) / 2;
            }
          },
          sampleRate: PcmFormat.sampleRate,
          frequency: 440 * math.pow(2, (key - 69) / 12).toDouble(),
          // Low notes ring longest; keep memory in check up top.
          maxSeconds: 8 - 5 * height,
        ),
      );
    }

    // One gain for the whole instrument keeps its own balance across keys.
    var peak = 0.0;
    for (final recording in recordings) {
      if (recording == null) continue;
      for (final s in recording.samples) {
        peak = math.max(peak, s.abs());
      }
    }
    final gain = peak == 0 ? 1.0 : 0.9 / peak;
    for (final recording in recordings) {
      if (recording == null) continue;
      final samples = recording.samples;
      for (var i = 0; i < samples.length; i++) {
        samples[i] *= gain;
      }
    }
    return recordings;
  }
}

class _Worker {
  const _Worker(this.isolate, this.requests, this.instruments);

  final Isolate isolate;
  final SendPort requests;
  final List<SynthInstrumentEntity> instruments;
}
