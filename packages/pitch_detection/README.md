# pitch_detection

Listens to PCM16 audio and says what is being played: a frequency, then its pitch
class, octave and how many cents it is off. Pure Dart: no Flutter, no I/O. The app
captures the audio and decides how to draw or name the result.

## Layout

```
lib/src/entities/    PitchClassEnum, MappedPitchEntity, PitchDetectionConfigEntity
lib/src/detection/   PitchDetector: PCM16 bytes → frequency (autocorrelation), or null on silence
lib/src/naming/      PitchClassFormat: frequency → pitch class, octave, MIDI number, expected frequency, cents
lib/src/tracking/    PitchNoteTracker: a frequency per window → notes starting and ending (NoteChangeEntity)
```

## Use

```dart
const detector = PitchDetector();
const mapper = PitchClassFormat();

final frequency = detector.detectFrequency(
  pcm16Bytes,
  44100,
  const PitchDetectionConfigEntity(minFrequency: 180, maxFrequency: 3500),
);

if (frequency != null) {
  final pitch = mapper.map(frequency);
  print('${pitch.pitchClass.name}${pitch.octave} ${pitch.centsOffset}');
}
```

`PitchDetector` and `PitchClassFormat` are `const` and stateless, so inject them and
share one instance. `PitchNoteTracker` remembers the note sounding: one per stream of
windows, released when the stream stops.

- **What's detected and how it's named stay separate.** Instrument knowledge (a
  violin's open strings, a guitar's tuning) belongs to the app, built on
  `MappedPitchEntity` or the raw frequency.
- **Pitch class labels** are the app's: packages have no l10n.
- **Changing detection** (thresholds, the window, the autocorrelation) is checked
  against recordings with known notes, not only the unit tests.

## Commands

```bash
flutter test
```
