import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dart_melty_soundfont/midi_file.dart';

import '../../domain/entities/synth_song_entity.dart';
import '../../domain/entities/synth_song_track_entity.dart';
import 'song_event.dart';

class SongEventFormat {
  const SongEventFormat();

  static const _velocity = 100;
  static const _hitSeconds = 1.5;

  List<SongEvent> ofMidi(Uint8List bytes, {required int sampleRate}) {
    final midi = MidiFile.fromByteData(ByteData.sublistView(bytes));

    return [
      for (var i = 0; i < midi.messages.length; i++)
        if (midi.messages[i].type == MidiMessageType.normal)
          SongEvent(
            midi.times[i].inMicroseconds * sampleRate ~/ 1000000,
            midi.messages[i].channel,
            midi.messages[i].command,
            midi.messages[i].data1,
            midi.messages[i].data2,
          ),
    ];
  }

  List<SongEvent> ofSong(
    SynthSongEntity song, {
    required int sampleRate,
  }) {
    final pitched = [
      for (var midiChannel = 0; midiChannel < 16; midiChannel++)
        if (midiChannel != SongEvent.percussionChannel) midiChannel,
    ];

    final events = <SongEvent>[];

    var noteIndex = 0;

    for (final track in song.tracks) {
      final channel = track.percussion
          ? SongEvent.percussionChannel
          : pitched[noteIndex++ % pitched.length];

      events
        ..add(SongEvent(0, channel, SongEvent.program, track.program, 0))
        ..addAll(_noteEvents(track, channel, sampleRate));
    }

    return _inOrder(events);
  }

  /// A key struck again while it sounds is let go only once, at its last end.
  List<SongEvent> _noteEvents(
    SynthSongTrackEntity track,
    int channel,
    int sampleRate,
  ) {
    final notes = track.notes;

    final events = <SongEvent>[];

    for (var i = 0; i + 2 < notes.length; i += 3) {
      final key = notes[i + 2].round();

      if (key < 0 || key > 127) {
        continue;
      }

      final start = (notes[i] * sampleRate).round();

      final seconds = track.percussion
          ? math.max(notes[i + 1], notes[i] + _hitSeconds)
          : notes[i + 1];

      final end = math.max(start + 1, (seconds * sampleRate).round());

      events
        ..add(SongEvent(start, channel, SongEvent.noteOn, key, _velocity))
        ..add(SongEvent(end, channel, SongEvent.noteOff, key, 0));
    }

    final held = <int, int>{};

    return [
      for (final event in _inOrder(events))
        if (event.startsNote
            ? (held[event.data1] = (held[event.data1] ?? 0) + 1) > 0
            : (held[event.data1] = held[event.data1]! - 1) == 0)
          event,
    ];
  }

  List<SongEvent> _inOrder(List<SongEvent> events) =>
      events..sort((event, otherEvent) {
        final byFrame = event.frame.compareTo(otherEvent.frame);

        return byFrame != 0
            ? byFrame
            : _rankInFrame(event).compareTo(_rankInFrame(otherEvent));
      });

  int _rankInFrame(SongEvent event) => event.startsNote
      ? 2
      : event.endsNote
      ? 1
      : 0;
}
