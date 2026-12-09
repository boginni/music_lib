import 'package:flutter/foundation.dart';

import 'note_mark_entity.dart';

class PlaybackFrameEntity {
  const PlaybackFrameEntity({
    required this.system,
    required this.quarters,
    this.marks = const [],
  });

  static const none = PlaybackFrameEntity(system: -1, quarters: 0);

  final int system;

  final double quarters;

  final List<NoteMarkEntity> marks;

  @override
  bool operator ==(Object other) =>
      other is PlaybackFrameEntity &&
      other.system == system &&
      other.quarters == quarters &&
      listEquals(other.marks, marks);

  @override
  int get hashCode => Object.hash(system, quarters, marks.length);
}
