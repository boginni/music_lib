import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';
import 'package:dart_melty_soundfont/soundfont.dart';

import 'records/sound_font_preset_record.dart';

class SoundFontRenderer {
  SoundFontRenderer(this.soundFont, {required this.sampleRate});

  final SoundFont soundFont;
  final int sampleRate;

  static const _velocity = 100;
  static const _block = 512;

  static const _tailSeconds = 2.0;

  List<SoundFontPresetRecord> get presets => [
    for (final preset in soundFont.presets)
      if (preset.bankNumber == 0 || preset.bankNumber == 128)
        SoundFontPresetRecord(
          program: preset.patchNumber,
          name: preset.name.trim(),
          isPercussion: preset.bankNumber == 128,
        ),
  ]..sort((a, b) => a.program.compareTo(b.program));

  static const _percussionChannel = 9;

  static const _hitSeconds = 1.5;

  Int16List render(Float64List notes, int program, {bool percussion = false}) {
    final synth = Synthesizer.load(
      soundFont,
      SynthesizerSettings(sampleRate: sampleRate, maximumPolyphony: 128),
    );

    final channel = percussion ? _percussionChannel : 0;

    synth.processMidiMessage(
      channel: channel,
      command: 0xC0,
      data1: program,
      data2: 0,
    );

    final events = _noteEvents(notes, percussion: percussion);
    final lastEnd = events.isEmpty ? 0 : events.last.frame;
    final total = lastEnd + (_tailSeconds * sampleRate).round();
    final samples = Int16List(total * 2);

    final leftBlock = Float32List(_block);

    final rightBlock = Float32List(_block);

    final held = <int, int>{};

    var frame = 0;

    var eventIndex = 0;

    while (frame < total) {
      while (eventIndex < events.length && events[eventIndex].frame <= frame) {
        _applyEvent(synth, channel, events[eventIndex++], held);
      }

      final blockEnd = eventIndex < events.length
          ? events[eventIndex].frame
          : total;
      final count = (blockEnd - frame).clamp(1, _block);
      final leftSamples = Float32List.sublistView(leftBlock, 0, count);

      final rightSamples = Float32List.sublistView(rightBlock, 0, count);

      synth.render(leftSamples, rightSamples);

      for (var i = 0; i < count; i++) {
        samples[(frame + i) * 2] = _toInt16(leftSamples[i]);
        samples[(frame + i) * 2 + 1] = _toInt16(rightSamples[i]);
      }

      frame += count;
    }

    return samples;
  }

  static void _applyEvent(
    Synthesizer synth,
    int channel,
    _Event event,
    Map<int, int> held,
  ) {
    if (event.on) {
      held[event.key] = (held[event.key] ?? 0) + 1;

      synth.noteOn(channel: channel, key: event.key, velocity: _velocity);

      return;
    }

    final remainingCount = (held[event.key] ?? 1) - 1;

    held[event.key] = remainingCount;

    if (remainingCount <= 0) {
      synth.noteOff(channel: channel, key: event.key);
    }
  }

  List<_Event> _noteEvents(Float64List notes, {required bool percussion}) {
    final events = <_Event>[];

    for (var i = 0; i + 2 < notes.length; i += 3) {
      final key = notes[i + 2].round();

      if (key < 0 || key > 127) {
        continue;
      }

      final start = (notes[i] * sampleRate).round();

      final seconds = percussion
          ? math.max(notes[i + 1], notes[i] + _hitSeconds)
          : notes[i + 1];

      final end = (seconds * sampleRate).round();

      events
        ..add(_Event(start, key, on: true))
        ..add(_Event(end > start ? end : start + 1, key, on: false));
    }

    return events..sort((event, otherEvent) {
      final byFrame = event.frame.compareTo(otherEvent.frame);

      if (byFrame != 0) {
        return byFrame;
      }

      return event.on == otherEvent.on ? 0 : (event.on ? 1 : -1);
    });
  }

  static int _toInt16(double value) =>
      (value * 32767).round().clamp(-32768, 32767);
}

class _Event {
  const _Event(this.frame, this.key, {required this.on});

  final int frame;
  final int key;
  final bool on;
}
