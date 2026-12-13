/// The notes a window started and ended, when several sound at once.
class NoteChangesEntity {
  const NoteChangesEntity({this.started = const [], this.ended = const []});

  static const none = NoteChangesEntity();

  final List<int> started;
  final List<int> ended;

  bool get isEmpty => started.isEmpty && ended.isEmpty;
}
