import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../domain/contracts/song_rendering.dart';
import '../domain/contracts/song_synth.dart';
import '../domain/entities/pcm_format.dart';
import '../domain/entities/synth_song_entity.dart';
import 'synth/song_events.dart';
import 'synth/song_notes.dart';
import 'synth/wavetable_drums.dart';
import 'synth/wavetable_synth.dart' as wavetable;

class SimpleSongSynth implements SongSynth {
  const SimpleSongSynth();

  @override
  Future<SongRendering> openMidi(Uint8List bytes) async =>
      openSong(await compute(_notesOf, bytes));

  @override
  Future<SongRendering> openSong(SynthSongEntity song) async =>
      _SimpleSongRendering(song);

  static SynthSongEntity _notesOf(Uint8List bytes) => SongNotes.of(
    SongEvents.ofMidi(bytes, sampleRate: PcmFormat.sampleRate),
    sampleRate: PcmFormat.sampleRate,
  );
}

class _SimpleSongRendering implements SongRendering {
  _SimpleSongRendering(this.song);

  static const _tailSeconds = 1.5;
  static const _gain = 0.7;

  final SynthSongEntity song;

  @override
  late final int frames = switch (song.tracks.fold(0.0, (last, track) {
    var end = last;
    for (var i = 1; i < track.notes.length; i += 3) {
      end = math.max(end, track.notes[i]);
    }
    return end;
  })) {
    0.0 => 0,
    final end => ((end + _tailSeconds) * PcmFormat.sampleRate).round(),
  };

  @override
  Future<Int16List> render(int from, int to) =>
      compute(_render, (song, from, to));

  @override
  void close() {}

  // Every note that sounds in the piece is synthesized from its start, so the
  // pieces join without a seam.
  static Int16List _render((SynthSongEntity, int, int) args) {
    final (song, from, to) = args;
    const rate = PcmFormat.sampleRate;
    final mix = Float64List((to - from) * 2);
    for (final track in song.tracks) {
      var origin = double.infinity;
      final sounding = <double>[];
      for (var i = 0; i + 2 < track.notes.length; i += 3) {
        final start = track.notes[i];
        final end = track.notes[i + 1];
        if (start * rate < to && (end + _tailSeconds) * rate > from) {
          sounding.addAll([
            start,
            math.min(end, to / rate),
            track.notes[i + 2],
          ]);
          origin = math.min(origin, start);
        }
      }
      if (sounding.isEmpty) {
        continue;
      }
      final first = (origin * rate).floor();
      final notes = Float64List.fromList(sounding);
      for (var i = 0; i < notes.length; i += 3) {
        notes[i] -= first / rate;
        notes[i + 1] -= first / rate;
      }
      final pcm = track.percussion
          ? synthesizeDrums(notes)
          : wavetable.synthesize(notes, track.program);
      for (var i = 0; i < mix.length; i++) {
        final at = i + (from - first) * 2;
        if (at >= 0 && at < pcm.length) {
          mix[i] += pcm[at] * _gain;
        }
      }
    }
    final out = Int16List(mix.length);
    for (var i = 0; i < out.length; i++) {
      out[i] = mix[i].round().clamp(-32768, 32767);
    }
    return out;
  }
}
