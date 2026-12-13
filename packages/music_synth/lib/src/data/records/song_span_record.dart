import '../../domain/entities/synth_song_entity.dart';

final class SongSpanRecord {
  const SongSpanRecord({
    required this.song,
    required this.from,
    required this.to,
  });

  final SynthSongEntity song;
  final int from;
  final int to;
}
