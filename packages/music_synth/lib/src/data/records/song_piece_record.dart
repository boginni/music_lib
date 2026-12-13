import 'dart:typed_data';

final class SongPieceRecord {
  const SongPieceRecord({
    required this.start,
    required this.pcm,
  });

  final int start;
  final Int16List pcm;
}
