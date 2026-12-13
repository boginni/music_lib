import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';
import 'package:dart_melty_soundfont/soundfont.dart';

import 'song_event.dart';
import 'records/channel_key_record.dart';

class SongRenderer {
  SongRenderer(
    SoundFont soundFont,
    this.events, {
    required this.sampleRate,
  }) : _synth = Synthesizer.load(
         soundFont,
         SynthesizerSettings(sampleRate: sampleRate, maximumPolyphony: 96),
       );

  static const _block = 512;
  static const _tailSeconds = 1.5;

  final List<SongEvent> events;
  final int sampleRate;
  final Synthesizer _synth;

  final _left = Float32List(_block);
  final _right = Float32List(_block);
  int _frame = 0;
  int _next = 0;

  /// Files often run on silently after their last note.
  late final int frames = switch (events.lastIndexWhere(
    (e) => e.startsNote || e.endsNote,
  )) {
    -1 => 0,
    final lastIndex =>
      events[lastIndex].frame + (_tailSeconds * sampleRate).round(),
  };

  Int16List render(int startFrame, int endFrame) {
    if (startFrame != _frame) {
      _startAt(startFrame);
    }

    final samples = Int16List(math.max(0, endFrame - startFrame) * 2);

    while (_frame < endFrame) {
      while (_next < events.length && events[_next].frame <= _frame) {
        _sendToSynth(events[_next++]);
      }

      final blockEnd = _next < events.length
          ? math.min(events[_next].frame, endFrame)
          : endFrame;
      final count = math.min(blockEnd - _frame, _block);
      final leftSamples = Float32List.sublistView(_left, 0, count);

      final rightSamples = Float32List.sublistView(_right, 0, count);

      _synth.render(leftSamples, rightSamples);

      for (var i = 0; i < count; i++) {
        final sampleIndex = (_frame - startFrame + i) * 2;

        samples[sampleIndex] = _toInt16(leftSamples[i]);
        samples[sampleIndex + 1] = _toInt16(rightSamples[i]);
      }

      _frame += count;
    }

    return samples;
  }

  /// The programs, volumes and pedals set so far, and the notes still held.
  void _startAt(int frame) {
    _synth.reset();

    final held = <ChannelKeyRecord, SongEvent>{};

    _next = 0;

    while (_next < events.length && events[_next].frame < frame) {
      final event = events[_next++];

      if (event.startsNote) {
        held[ChannelKeyRecord(channel: event.channel, key: event.data1)] =
            event;
      } else if (event.endsNote) {
        held.remove(ChannelKeyRecord(channel: event.channel, key: event.data1));
      } else {
        _sendToSynth(event);
      }
    }

    held.values
        .where((e) => e.channel != SongEvent.percussionChannel)
        .forEach(_sendToSynth);

    _frame = frame;
  }

  void _sendToSynth(SongEvent event) => _synth.processMidiMessage(
    channel: event.channel,
    command: event.command,
    data1: event.data1,
    data2: event.data2,
  );

  static int _toInt16(double value) =>
      (value * 32767).round().clamp(-32768, 32767);
}
