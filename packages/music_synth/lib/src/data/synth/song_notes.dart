import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/synth_song_entity.dart';
import '../../domain/entities/synth_song_track_entity.dart';
import 'song_event.dart';

// A MIDI file's events as plain notes, for a synth that knows no events: the
// pedal lengthens the notes, the other controllers are lost.
abstract final class SongNotes {
  static SynthSongEntity of(List<SongEvent> events, {required int sampleRate}) {
    final tracks = <(int, int), List<double>>{};
    final programs = List.filled(16, 0);
    final pedals = List.filled(16, false);
    final held = <(int, int), (int, int)>{};
    final sustained = <(int, int), (int, int)>{};

    void end((int, int) key, (int, int)? note, int frame) {
      if (note == null) {
        return;
      }
      final (start, program) = note;
      (tracks[(key.$1, program)] ??= [])
        ..add(start / sampleRate)
        ..add(math.max(frame, start + 1) / sampleRate)
        ..add(key.$2.toDouble());
    }

    for (final e in events) {
      final key = (e.channel, e.data1);
      if (e.startsNote) {
        end(key, held.remove(key) ?? sustained.remove(key), e.frame);
        held[key] = (e.frame, programs[e.channel]);
      } else if (e.endsNote) {
        final note = held.remove(key);
        if (note != null && pedals[e.channel]) {
          sustained[key] = note;
        } else {
          end(key, note, e.frame);
        }
      } else if (e.command == SongEvent.program) {
        programs[e.channel] = e.data1;
      } else if (e.command == SongEvent.control &&
          e.data1 == SongEvent.holdPedal) {
        pedals[e.channel] = e.data2 >= 64;
        if (!pedals[e.channel]) {
          for (final k in [...sustained.keys.where((k) => k.$1 == e.channel)]) {
            end(k, sustained.remove(k), e.frame);
          }
        }
      }
    }
    final last = events.isEmpty ? 0 : events.last.frame;
    for (final MapEntry(:key, :value) in {...held, ...sustained}.entries) {
      end(key, value, last);
    }
    return SynthSongEntity(
      tracks: [
        for (final MapEntry(key: (channel, program), value: notes)
            in tracks.entries)
          SynthSongTrackEntity(
            notes: Float64List.fromList(notes),
            program: program,
            percussion: channel == SongEvent.percussionChannel,
          ),
      ],
    );
  }
}
