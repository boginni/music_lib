# music_lib

Flutter packages shared by the music apps:
- `music_transcriber`: recording → sheet music;
- `vaibe_piano`: a virtual piano with play-along;
- `violin_app`: microphone → pitch and spectrum.

| Package | Holds |
| --- | --- |
| `sheet_music` | The score model and timing, its engraving, and `ScoreView` (stores, controller, components) following a `ScorePlayhead`. Draws with the Bravura font from `music_assets`. |
| `music_assets` | Assets shared by the packages and apps: the Bravura SMuFL music font (`MusicFonts`). |
| `music_synth` | Notes → audio with a General MIDI SoundFont (supplied by the app) or a built-in wavetable synth, all at once or, for a song or MIDI file, as it plays (`SongSynth`, `SongPlayer`); the instrument list and `GeneralMidiInstrumentEnum`; mixing tracks (`PcmMixer`); the mixer widgets (sound selector, track cards, instrument dropdown); and `PcmPlayer` streaming to the speakers (PipeWire on Linux). |
| `media_playback_components` | One player for every kind of media (`MediaPlayerController` over `MediaEngine`s: MIDI and notes through `music_synth`, recordings through SoLoud) and its widgets: preview button and progress, transport, waveform. |
| `media_file_picker` | `MediaFilePickerPlugin`: the player inside `feature_custom_file_picker`'s rows. Needs `feature_support_lib` next to this repo. |
| `pitch_detection` | Pitch from PCM16 audio by autocorrelation, and its name: pitch class, octave, cents. Pure Dart. |

## Using a package

The apps sit next to this repo and depend on it by path:

```yaml
dependencies:
  sheet_music:
    path: ../music_lib/packages/sheet_music
```

The apps build against whatever is in this folder, uncommitted changes included. Once
the repo has a remote, switch to git dependencies pinned to a tag, so each app picks
when to move to a new version:

```yaml
  sheet_music:
    git:
      url: <remote>
      path: packages/sheet_music
      ref: sheet_music-v0.1.0
```

## Commands

```bash
flutter pub get                 # from the root: one workspace
cd packages/sheet_music && flutter test
flutter analyze
```
