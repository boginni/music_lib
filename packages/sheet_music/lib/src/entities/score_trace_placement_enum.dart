// Where a trace's points sit on the staff.
enum ScoreTracePlacementEnum {
  // At the head of the note nearest the pitch, bent from it by its cents,
  // a semitone per the trace's `semitone` staff spaces.
  nearestNote,

  // At the pitch itself, linear between the notes' places on the staff: a
  // white key on its line or space, a black key halfway between its
  // neighbours.
  pitch,
}
