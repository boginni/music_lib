import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../fixtures/midi_fixture.dart';

final _soundFont =
    Platform.environment['SOUNDFONT'] ??
    '../../../music_transcriber/packages/app_assets/assets/resources/'
        'fluid_r3_gm.sf2';

const _rate = PcmFormat.sampleRate;

int _peak(Int16List pcm) => pcm.fold(0, (p, v) => math.max(p, v.abs()));

void main() {
  final soundFont = SoundFontSynth(
    loadSoundFont: () async =>
        ByteData.sublistView(await File(_soundFont).readAsBytes()),
  );

  for (final (name, SongSynth synth) in [
    ('the SoundFont', soundFont),
    ('the simple synth', const SimpleSongSynth()),
  ]) {
    group('given $name', () {
      final skip = synth == soundFont && !File(_soundFont).existsSync();

      test(
        'when a MIDI file is opened '
        'then it lasts until its last note has rung, and sounds',
        () async {
          final song = await synth.openMidi(twoNotesMidiFixture);

          expect(song.frames, closeTo(3.5 * _rate, 10));
          expect(_peak(await song.render(0, _rate ~/ 2)), greaterThan(500));
          song.close();
        },
        skip: skip,
      );

      test(
        'when a song of notes is rendered in pieces '
        'then they join into the whole',
        () async {
          final notes = SynthSongEntity(
            tracks: [
              SynthSongTrackEntity(
                notes: Float64List.fromList([0, 0.6, 60, 0.3, 0.9, 64]),
              ),
            ],
          );
          final song = await synth.openSong(notes);
          final whole = await song.render(0, _rate);
          final pieces = [
            ...await song.render(0, 10000),
            ...await song.render(10000, 30000),
            ...await song.render(30000, _rate),
          ];

          expect(pieces, whole);
        },
        skip: skip,
      );

      test(
        'when it starts in the middle of a note '
        'then the note is heard',
        () async {
          final song = await synth.openMidi(twoNotesMidiFixture);
          final middle = (_rate * 1.5).round();

          final pcm = await song.render(middle, middle + _rate ~/ 4);

          expect(_peak(pcm), greaterThan(500));
        },
        skip: skip,
      );

      test(
        'when the bytes are no MIDI file '
        'then opening fails',
        () => expectLater(
          synth.openMidi(Uint8List.fromList(List.filled(64, 7))),
          throwsA(anything),
        ),
        skip: skip,
      );
    });
  }
}
