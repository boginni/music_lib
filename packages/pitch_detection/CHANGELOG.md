## Unreleased

- Breaking: `PitchClassMapper` is `PitchClassFormat`, and `Fft.magnitudes` is
  `fftMagnitudes`.
- Breaking: `MultiPitchReadingEntity.pitches` holds `PitchStrengthRecord`s, a
  class with the same fields as the record it was.
- `PitchDetector.detect` returns a `PitchReadingEntity`: the window's loudness
  (`rms`), its pitch and its `clarity` (0 to 1). `detectFrequency` is unchanged.
- `PitchDetectionConfigEntity.method` (`PitchMethodEnum`: `autocorrelation`, the
  default and the old method, or `mcleod`, McLeod's normalized square difference,
  which favours the note over its harmonics), `minClarity` (default 0: no floor)
  and `peakThreshold` (McLeod's, default 0.9).
- `PitchReadingFilter` with `PitchFilterConfigEntity`, each rule off by default:
  a gate relative to the loudest recent window (`gateDecibels`, `gateWindows`),
  jumps taken only once several windows agree (`maxJumpCents`, `jumpWindows`), and
  a running `median`.
- Added `PitchNoteTracker` (moved from `vaibe_piano`'s `MicrophoneNoteModel`): turns
  the frequency found in each window into notes starting and ending
  (`NoteChangeEntity`), once `confirm` windows agree, one note at a time.
- Added `MappedPitchEntity.midiNumber`.
- Added `PitchNoteTracker.releaseAfter` (windows of silence before a note ends,
  `confirm` by default) and `holdCents` (how far a held note's pitch may drift and
  stay that note, `maxCents` by default), so a long note with dropouts or vibrato
  isn't heard as struck again. The defaults keep the old behaviour.
- Added `MultiPitchDetector`: the notes sounding together in a window
  (`MultiPitchReadingEntity`, each pitch with its strength, strongest first), by
  Klapuri's iterative estimation and cancellation over the spectrum. Set by
  `MultiPitchConfigEntity`: the range, `maxNotes`, `minStrength` (a note weaker
  than this share of the strongest is dropped), `harmonics` and `minFundamental`
  (a note whose own fundamental is missing, made of a chord's partials, is
  dropped). Give it about 4096 samples at 44.1 kHz. Checked on synthetic chords
  and violin tones: a note an octave or a twelfth above another is missed, as its
  partials are all the lower note's.
- Added `MultiPitchNoteTracker`: the notes starting and ending
  (`NoteChangesEntity`) from several pitches per window, each confirmed, held and
  released on its own; `replaceCents` lets a note moving end the one it came from.

## 0.0.1

- Moved from `violin_app`: `PitchDetector`, `PitchClassMapper`, `PitchClassEnum` and
  `MappedPitchEntity`, unchanged.
- `PitchDetectionConfigEntity`: the detector's part of the app's
  `DetectionConfigEntity` (`minFrequency`, `maxFrequency`, `silenceRmsThreshold`, same
  defaults). `PitchDetector.detectFrequency` takes it instead.
