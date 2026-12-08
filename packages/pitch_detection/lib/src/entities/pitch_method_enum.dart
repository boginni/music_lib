// How a window's pitch is found.
enum PitchMethodEnum {
  // The strongest autocorrelation peak: the original method. Short periods
  // add up more samples, so a strong harmonic can win over the note.
  autocorrelation,

  // McLeod's normalized square difference: the first peak nearly as high as
  // the highest, so the note wins over its harmonics.
  mcleod,
}
