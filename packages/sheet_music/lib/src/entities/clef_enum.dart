enum ClefEnum {
  treble,
  bass,

  // Bass clef sounding an octave lower (bass guitar, contrabass).
  bass8vb,

  // Unpitched: positions follow the treble staff (kick F4, snare C5).
  percussion;

  // Diatonic index of the bottom staff line (E4 treble, G2 bass).
  int get bottomLine => this == treble || this == percussion ? 30 : 18;
}
