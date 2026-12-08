// What a PitchNoteTracker heard change in one window: the MIDI note that
// ended, the one that started, either or both.
class NoteChangeEntity {
  const NoteChangeEntity({this.ended, this.started});

  static const none = NoteChangeEntity();

  final int? ended;
  final int? started;

  bool get isNone => ended == null && started == null;

  @override
  bool operator ==(Object other) =>
      other is NoteChangeEntity &&
      other.ended == ended &&
      other.started == started;

  @override
  int get hashCode => Object.hash(ended, started);

  @override
  String toString() => 'NoteChangeEntity(ended: $ended, started: $started)';
}
