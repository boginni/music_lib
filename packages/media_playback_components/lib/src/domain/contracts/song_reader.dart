import 'package:music_synth/music_synth.dart';

import '../entities/media_entity.dart';

/// Turns a kind of file into a song the synth plays. An app writes one for each
/// format of its own.
abstract interface class SongReader {
  bool supports(MediaEntity media);

  Future<SongRendering> open(MediaEntity media, SongSynth synth);
}
