import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../domain/contracts/song_rendering.dart';
import '../domain/contracts/song_synth.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_song_entity.dart';
import 'synth/song_event_format.dart';
import 'synth/song_notes_format.dart';
import 'synth/wavetable_drums.dart';
import 'synth/wavetable_synth.dart' as wavetable;
import 'records/song_span_record.dart';

class SimpleSongSynth implements SongSynth {
  const SimpleSongSynth();

  @override
  Future<SongRendering> openMidi(Uint8List bytes) async =>
      openSong(await compute(_notesOf, bytes));

  @override
  Future<SongRendering> openSong(SynthSongEntity song) async =>
      _SimpleSongRendering(song);

  static SynthSongEntity _notesOf(Uint8List bytes) =>
      const SongNotesFormat().songOf(
        const SongEventFormat().ofMidi(bytes, sampleRate: pcmSampleRate),
        sampleRate: pcmSampleRate,
      );
}

class _SimpleSongRendering implements SongRendering {
  _SimpleSongRendering(this.song);

  static const _tailSeconds = 1.5;
  static const _gain = 0.7;

  final SynthSongEntity song;

  @override
  late final int frames = switch (song.tracks.fold(0.0, (latestEnd, track) {
    var end = latestEnd;

    for (var i = 1; i < track.notes.length; i += 3) {
      end = math.max(end, track.notes[i]);
    }

    return end;
  })) {
    0.0 => 0,
    final end => ((end + _tailSeconds) * pcmSampleRate).round(),
  };

  @override
  Future<Int16List> render(int from, int to) =>
      compute(_renderSpan, SongSpanRecord(song: song, from: from, to: to));

  @override
  void close() {}

  /// Every note that sounds in the piece is synthesized from its start, so the
  /// pieces join without a seam.
  static Int16List _renderSpan(SongSpanRecord span) {
    final song = span.song;

    final startFrame = span.from;

    final endFrame = span.to;

    const rate = pcmSampleRate;

    final mix = Float64List((endFrame - startFrame) * 2);

    for (final track in song.tracks) {
      var origin = double.infinity;

      final sounding = <double>[];

      for (var i = 0; i + 2 < track.notes.length; i += 3) {
        final start = track.notes[i];
        final end = track.notes[i + 1];

        if (start * rate < endFrame &&
            (end + _tailSeconds) * rate > startFrame) {
          sounding.addAll([
            start,
            math.min(end, endFrame / rate),
            track.notes[i + 2],
          ]);

          origin = math.min(origin, start);
        }
      }

      if (sounding.isEmpty) {
        continue;
      }

      final firstFrame = (origin * rate).floor();
      final notes = Float64List.fromList(sounding);

      for (var i = 0; i < notes.length; i += 3) {
        notes[i] -= firstFrame / rate;
        notes[i + 1] -= firstFrame / rate;
      }

      final pcm = track.percussion
          ? synthesizeDrums(notes)
          : wavetable.synthesize(notes, track.program);

      for (var i = 0; i < mix.length; i++) {
        final sampleIndex = i + (startFrame - firstFrame) * 2;

        if (sampleIndex >= 0 && sampleIndex < pcm.length) {
          mix[i] += pcm[sampleIndex] * _gain;
        }
      }
    }

    final samples = Int16List(mix.length);

    for (var i = 0; i < samples.length; i++) {
      samples[i] = mix[i].round().clamp(-32768, 32767);
    }

    return samples;
  }
}
