import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';
import 'package:dart_melty_soundfont/region_pair.dart';
import 'package:flutter/foundation.dart';

import '../domain/contracts/key_sampler.dart';
import '../domain/entities/key_sample_entity.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_instrument_entity.dart';
import '../domain/held_note_reader.dart';
import 'sound_font_preset_format.dart';
import 'records/bank_program_record.dart';
import 'records/key_sampler_ready_record.dart';
import 'records/key_samples_request_record.dart';
import 'records/sound_font_isolate_record.dart';

class SoundFontKeySampler implements KeySampler {
  SoundFontKeySampler({required this.loadSoundFont});

  final Future<ByteData> Function() loadSoundFont;

  static const _velocity = 100;

  Future<_Worker>? _worker;

  @override
  Future<List<SynthInstrumentEntity>> instruments() async =>
      (await (_worker ??= _startWorker())).instruments;

  @override
  Future<List<KeySampleEntity?>> keySamples(
    SynthInstrumentEntity instrument, {
    required int lowest,
    required int highest,
  }) async {
    final worker = await (_worker ??= _startWorker());
    final reply = ReceivePort();

    worker.requests.send(
      KeySamplesRequestRecord(
        reply: reply.sendPort,
        instrument: instrument,
        lowest: lowest,
        highest: highest,
      ),
    );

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
    } catch (error) {
      debugPrint('The key worker had not started: $error');
    }
  }

  Future<_Worker> _startWorker() async {
    try {
      final data = await loadSoundFont();

      final replies = ReceivePort();

      final errors = ReceivePort();
      final isolate = await Isolate.spawn(
        _runWorker,
        SoundFontIsolateRecord(
          replies: replies.sendPort,
          bytes: TransferableTypedData.fromList([data.buffer.asUint8List()]),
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
          case KeySamplerReadyRecord(:final requests, :final instruments):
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

  static void _runWorker(SoundFontIsolateRecord start) {
    final main = start.replies;

    final Synthesizer synth;

    final Map<BankProgramRecord, String> names;

    try {
      final data = start.bytes.materialize().asByteData();

      names = const SoundFontPresetFormat().readNames(data);

      synth = Synthesizer.loadByteData(
        data,

        SynthesizerSettings(
          sampleRate: pcmSampleRate,
          maximumPolyphony: 16,
          enableReverbAndChorus: false,
        ),
      );
    } catch (e) {
      main.send('Could not read the SoundFont: $e');

      return;
    }

    final requests = ReceivePort();

    main.send(
      KeySamplerReadyRecord(
        requests: requests.sendPort,
        instruments: [
          for (final preset in synth.soundFont.presets)
            SynthInstrumentEntity(
              program: preset.patchNumber,
              name:
                  names[BankProgramRecord(
                    bank: preset.bankNumber,
                    program: preset.patchNumber,
                  )] ??
                  preset.name.trim(),
              bank: preset.bankNumber,
              percussion: preset.bankNumber >= 128,
            ),
        ],
      ),
    );

    requests.listen((message) {
      final request = message as KeySamplesRequestRecord;
      final instrument = request.instrument;

      try {
        request.reply.send(
          _recordKeys(synth, instrument, request.lowest, request.highest),
        );
      } catch (e) {
        request.reply.send('Could not render ${instrument.name}: $e');
      }
    });
  }

  static List<KeySampleEntity?> _recordKeys(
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
      var leftSamples = Float32List(0);
      var rightSamples = Float32List(0);

      recordings.add(
        const HeldNoteReader().record(
          (chunk) {
            if (leftSamples.length != chunk.length) {
              leftSamples = Float32List(chunk.length);
              rightSamples = Float32List(chunk.length);
            }

            synth.render(leftSamples, rightSamples);

            for (var i = 0; i < chunk.length; i++) {
              chunk[i] = (leftSamples[i] + rightSamples[i]) / 2;
            }
          },
          sampleRate: pcmSampleRate,
          frequency: 440 * math.pow(2, (key - 69) / 12).toDouble(),

          maxSeconds: 8 - 5 * height,
        ),
      );
    }

    var peak = 0.0;

    for (final recording in recordings) {
      if (recording == null) continue;

      for (final sample in recording.samples) {
        peak = math.max(peak, sample.abs());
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
      for (var i = 0; i < recordings.length; i++)
        if (recordings[i] case final recording?)
          KeySampleEntity(
            recording.samples,
            loopStart: recording.loopStart,
            release: preset == null ? null : _releaseOf(preset, lowest + i),
          )
        else
          null,
    ];
  }

  static double? _releaseOf(Preset preset, int key) {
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
