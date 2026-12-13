import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/synth_song_entity.dart';
import '../../domain/entities/synth_song_track_entity.dart';
import 'song_event.dart';
import 'records/channel_key_record.dart';
import 'records/channel_program_record.dart';
import 'records/held_program_note_record.dart';

/// A MIDI file's events as plain notes, for a synth that knows no events: the
/// pedal lengthens the notes, the other controllers are lost.
class SongNotesFormat {
  const SongNotesFormat();

  SynthSongEntity songOf(List<SongEvent> events, {required int sampleRate}) {
    final tracks = <ChannelProgramRecord, List<double>>{};

    final programs = List.filled(16, 0);

    final pedals = List.filled(16, false);

    final held = <ChannelKeyRecord, HeldProgramNoteRecord>{};

    final sustained = <ChannelKeyRecord, HeldProgramNoteRecord>{};

    void end(ChannelKeyRecord key, HeldProgramNoteRecord? note, int frame) {
      if (note == null) {
        return;
      }

      final track = ChannelProgramRecord(
        channel: key.channel,
        program: note.program,
      );

      (tracks[track] ??= [])
        ..add(note.startFrame / sampleRate)
        ..add(math.max(frame, note.startFrame + 1) / sampleRate)
        ..add(key.key.toDouble());
    }

    for (final event in events) {
      final key = ChannelKeyRecord(channel: event.channel, key: event.data1);

      if (event.startsNote) {
        end(key, held.remove(key) ?? sustained.remove(key), event.frame);

        held[key] = HeldProgramNoteRecord(
          startFrame: event.frame,
          program: programs[event.channel],
        );
      } else if (event.endsNote) {
        final note = held.remove(key);

        if (note != null && pedals[event.channel]) {
          sustained[key] = note;
        } else {
          end(key, note, event.frame);
        }
      } else if (event.command == SongEvent.program) {
        programs[event.channel] = event.data1;
      } else if (event.command == SongEvent.control &&
          event.data1 == SongEvent.holdPedal) {
        pedals[event.channel] = event.data2 >= 64;

        if (!pedals[event.channel]) {
          for (final noteKey in [
            ...sustained.keys.where((k) => k.channel == event.channel),
          ]) {
            end(noteKey, sustained.remove(noteKey), event.frame);
          }
        }
      }
    }

    final lastFrame = events.isEmpty ? 0 : events.last.frame;

    for (final MapEntry(:key, :value) in {...held, ...sustained}.entries) {
      end(key, value, lastFrame);
    }

    return SynthSongEntity(
      tracks: [
        for (final MapEntry(key: track, value: notes) in tracks.entries)
          SynthSongTrackEntity(
            notes: Float64List.fromList(notes),
            program: track.program,
            percussion: track.channel == SongEvent.percussionChannel,
          ),
      ],
    );
  }
}
