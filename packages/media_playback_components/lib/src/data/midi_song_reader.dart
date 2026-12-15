import 'package:music_synth/music_synth.dart';
import 'package:platform_io/platform_io.dart';

import '../domain/contracts/song_reader.dart';
import '../domain/entities/media_entity.dart';

class MidiSongReader implements SongReader {
  const MidiSongReader({this.files});

  /// Null for this platform's.
  final FileSystemDatasource? files;

  static const extensions = ['mid', 'midi'];

  @override
  bool supports(MediaEntity media) => extensions.contains(media.extension);

  @override
  Future<SongRendering> open(MediaEntity media, SongSynth synth) async =>
      synth.openMidi(
        await (files ?? FileSystemDatasource.forThisPlatform()).readBytes(
          media.path,
        ),
      );
}
