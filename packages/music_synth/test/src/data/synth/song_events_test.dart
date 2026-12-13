import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/src/data/synth/song_event.dart';
import 'package:music_synth/src/data/synth/song_event_format.dart';
import 'package:music_synth/src/data/synth/song_notes_format.dart';
import 'package:music_synth/music_synth.dart';

import '../../../fixtures/midi_fixture.dart';

void main() {
  test(
    'given a key struck again while it sounds '
    'when the song is turned into events '
    'then it is let go once, at its last end',
    () {
      final events = const SongEventFormat().ofSong(
        SynthSongEntity(
          tracks: [
            SynthSongTrackEntity(
              notes: Float64List.fromList([0, 2, 60, 1, 3, 60]),
            ),
          ],
        ),
        sampleRate: 10,
      );

      expect(events.where((e) => e.startsNote).map((e) => e.frame), [0, 10]);
      expect(events.where((e) => e.endsNote).map((e) => e.frame), [30]);
    },
  );

  test(
    'given a pitched track and a kit '
    'when the song is turned into events '
    'then the kit is on the percussion channel',
    () {
      final hit = Float64List.fromList([0, 0.1, 38]);
      final events = const SongEventFormat().ofSong(
        SynthSongEntity(
          tracks: [
            SynthSongTrackEntity(notes: hit, program: 40),
            SynthSongTrackEntity(notes: hit, percussion: true),
          ],
        ),
        sampleRate: 10,
      );

      expect(events.map((e) => e.channel).toSet(), {
        0,
        SongEvent.percussionChannel,
      });
    },
  );

  test(
    'given a note let go with the pedal down '
    'when the file is read as notes '
    'then it lasts until the pedal comes up',
    () {
      final song = const SongNotesFormat().songOf(
        const SongEventFormat().ofMidi(
          midiFixture([
            (0, [0xC0, 40]),
            (0, [0xB0, 64, 127]),
            (0, [0x90, 60, 90]),
            (480, [0x80, 60, 0]),
            (480, [0xB0, 64, 0]),
          ]),
          sampleRate: 1000,
        ),
        sampleRate: 1000,
      );

      expect(song.tracks.single.program, 40);
      expect(song.tracks.single.notes, [0, 1, 60]);
    },
  );
}
