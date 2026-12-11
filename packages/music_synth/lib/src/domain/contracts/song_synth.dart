import 'dart:typed_data';

import '../entities/synth_song_entity.dart';
import 'song_rendering.dart';

abstract interface class SongSynth {
  Future<SongRendering> openMidi(Uint8List bytes);

  Future<SongRendering> openSong(SynthSongEntity song);
}
