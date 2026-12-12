import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';
import 'package:dart_melty_soundfont/region_pair.dart';

import '../domain/contracts/key_sampler.dart';
import '../domain/entities/key_sample_entity.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_instrument_entity.dart';
import '../domain/held_note_recorder.dart';
import 'soundfont_preset_names.dart';

class SoundFontKeySampler implements KeySampler {
  SoundFontKeySampler({required this.loadSoundFont});

  final Future<ByteData> Function() loadSoundFont;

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

  Future<void> dispose() async {
    final worker = _worker;
    _worker = null;
    try {
      (await worker)?.isolate.kill();
    } catch (_) {}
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
    final Map<(int, int), String> names;
    try {
      final data = bytes.materialize().asByteData();
      names = SoundFontPresetNames.read(data);
      synth = Synthesizer.loadByteData(
        data,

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
            name: names[(p.bankNumber, p.patchNumber)] ?? p.name.trim(),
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
    final channel = instrument.percussion ? Synthesizer.percussionChannel : 0;
    final bank = instrument.percussion
        ? instrument.bank - 128
        : instrument.bank;

    final recordings = <KeySampleEntity?>[];
    for (var key = lowest; key <= highest; key++) {
      synth.reset();
      synth.processMidiMessage(
        channel: channel,
        command: 0xB0,
        data1: 0x00,
        data2: bank,
      );
      synth.processMidiMessage(
        channel: channel,
        command: 0xC0,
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

          maxSeconds: 8 - 5 * height,
        ),
      );
    }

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
    final preset = synth.soundFont.presets
        .where(
          (p) =>
              p.patchNumber == instrument.program &&
              p.bankNumber == instrument.bank,
        )
        .firstOrNull;
    return [
      for (final (i, recording) in recordings.indexed)
        if (recording == null)
          null
        else
          KeySampleEntity(
            recording.samples,
            loopStart: recording.loopStart,
            release: preset == null ? null : _release(preset, lowest + i),
          ),
    ];
  }

  static double? _release(Preset preset, int key) {
    double? longest;
    for (final presetRegion in preset.regions) {
      if (!presetRegion.contains(key, _velocity)) continue;
      for (final region in presetRegion.instrument.regions) {
        if (!region.contains(key, _velocity)) continue;
        final release = RegionPair(
          preset: presetRegion,
          instrument: region,
        ).releaseVolumeEnvelope();
        longest = math.max(longest ?? 0, release);
      }
    }
    return longest;
  }
}

class _Worker {
  const _Worker(this.isolate, this.requests, this.instruments);

  final Isolate isolate;
  final SendPort requests;
  final List<SynthInstrumentEntity> instruments;
}
