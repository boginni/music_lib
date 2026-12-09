enum ClefEnum {
  treble,
  bass,

  bass8vb,

  percussion;

  int get bottomLine => this == treble || this == percussion ? 30 : 18;
}
