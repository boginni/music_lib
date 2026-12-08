## Unreleased

- Added `PitchNoteTracker` (moved from `vaibe_piano`'s `MicrophoneNoteModel`): turns
  the frequency found in each window into notes starting and ending
  (`NoteChangeEntity`), once `confirm` windows agree, one note at a time.
- Added `MappedPitchEntity.midiNumber`.

## 0.0.1

- Moved from `violin_app`: `PitchDetector`, `PitchClassMapper`, `PitchClassEnum` and
  `MappedPitchEntity`, unchanged.
- `PitchDetectionConfigEntity`: the detector's part of the app's
  `DetectionConfigEntity` (`minFrequency`, `maxFrequency`, `silenceRmsThreshold`, same
  defaults). `PitchDetector.detectFrequency` takes it instead.
