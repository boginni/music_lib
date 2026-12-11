import 'dart:math' as math;

import 'package:dart_melty_soundfont/dart_melty_soundfont.dart';
import 'package:dart_melty_soundfont/soundfont.dart';

import 'song_event.dart';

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

  // Files often run on silently after their last note.
  late final int frames = switch (events.lastIndexWhere(
    (e) => e.startsNote || e.endsNote,
  )) {
    -1 => 0,
    final last => events[last].frame + (_tailSeconds * sampleRate).round(),
  };

  Int16List render(int from, int to) {
    if (from != _frame) {
      _startAt(from);
    }
    final out = Int16List(math.max(0, to - from) * 2);
    while (_frame < to) {
      while (_next < events.length && events[_next].frame <= _frame) {
        _send(events[_next++]);
      }
      final until = _next < events.length
          ? math.min(events[_next].frame, to)
          : to;
      final count = math.min(until - _frame, _block);
      final left = Float32List.sublistView(_left, 0, count);
      final right = Float32List.sublistView(_right, 0, count);
      _synth.render(left, right);
      for (var i = 0; i < count; i++) {
        final at = (_frame - from + i) * 2;
        out[at] = _toInt16(left[i]);
        out[at + 1] = _toInt16(right[i]);
      }
      _frame += count;
    }
    return out;
  }

  // The programs, volumes and pedals set so far, and the notes still held.
  void _startAt(int frame) {
    _synth.reset();
    final held = <(int, int), SongEvent>{};
    _next = 0;
    while (_next < events.length && events[_next].frame < frame) {
      final event = events[_next++];
      if (event.startsNote) {
        held[(event.channel, event.data1)] = event;
      } else if (event.endsNote) {
        held.remove((event.channel, event.data1));
      } else {
        _send(event);
      }
    }
    held.values
        .where((e) => e.channel != SongEvent.percussionChannel)
        .forEach(_send);
    _frame = frame;
  }

  void _send(SongEvent event) => _synth.processMidiMessage(
    channel: event.channel,
    command: event.command,
    data1: event.data1,
    data2: event.data2,
  );

  static int _toInt16(double v) => (v * 32767).round().clamp(-32768, 32767);
}
