enum ClefEnum {
  treble,
  bass,

  bass8vb,

  percussion,

  /// The C clef on the middle line: the viola's.
  alto;

  int get bottomLine => switch (this) {
    treble || percussion => 30,
    alto => 24,
    bass || bass8vb => 18,
  };
}
