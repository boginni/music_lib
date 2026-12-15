## Unreleased

- `SynthMixerComponent`: `instrumentPickers` gives a track its own sound menu,
  and `sound` and `onSound` are optional: without them the whole-mix switch
  isn't shown, for apps where each track has its own sound (vaibe_piano).
- `dart_melty_soundfont` comes from `third_party/` (see its `VENDORED.md`):
  2.0.0 with one literal changed so the package builds for the web.
- No `dart:io`: `PipeWireAudioOutput` starts `pw-play` through `platform_io`'s
  `ProcessDatasource` (optional `processes`, this platform's by default), and
  `SimpleKeySampler` renders with `compute`, inline on the web.
- Breaking: classes that only held statics are gone. `PcmFormat.sampleRate` and
  `PcmFormat.channels` are `pcmSampleRate` and `pcmChannels`, `PcmMixer.mix` is
  `mixPcm`, and `HeldNoteRecorder.record` is `const HeldNoteReader().record`.
- `SoundFontKeySampler.instruments`: preset names end at their first zero byte, so
  what a font leaves after it no longer shows as symbols (`dart_melty_soundfont`
  keeps it; Jeux 1.4 has it in 181 of 204 names).
- `KeySampleEntity.release`: how long the key takes to fall silent once let go, in
  seconds, as the SoundFont says (`SoundFontKeySampler`; null for the synth piano),
  so a live player can let each sound go as it should: an organ at once, a bell slowly.
- Songs heard as soon as they are opened, rendered in pieces while they play:
  - `SongSynth` opens a MIDI file (`openMidi`) or plain notes (`openSong`,
    `SynthSongEntity`) as a `SongRendering`. `SoundFontSynth` now implements it too, on
    the same worker; `SimpleSongSynth` is the built-in synth's.
  - `SongPlayer` plays a `SongRendering` through `PcmPlayer`, a few seconds ahead.
- `SoundFontSynth.dispose` lets go of the SoundFont.
- `PcmPlayer`: stopping, or playing something else, while the output is still opening no
  longer leaves the first sound playing.
- Added `KeySampler`, instruments as one sample per key for live players
  (`KeySampleEntity`: mono samples and the frame a held key loops back to), with two
  implementations moved from `vaibe_piano`:
  - `SoundFontKeySampler`: every preset of a SoundFont, every bank, recorded key by
    key in a worker isolate (`dispose` ends it).
  - `SimpleKeySampler`: the synth piano (additive partials), no SoundFont needed.
- Added `HeldNoteRecorder` (moved from `vaibe_piano`): records a held key, cut once
  silent or looped seamlessly once steady.
- Added `GeneralMidiInstrumentEnum.ofName`, the program an instrument's name stands
  for, in English or Portuguese (moved from `vaibe_piano`'s `GeneralMidiProgramModel`).
- Added `SynthInstrumentEntity.bank` (default 0), part of its equality.
- Added `SynthTrackCardWidget.instrumentPicker`: a widget shown instead of the
  instrument dropdown.

## 0.0.1

- Moved from music_transcriber:
  - `SoundFontRenderer` and its worker, now `SoundFontSynth`. It takes a
    `loadSoundFont` callback instead of an asset bundle and key.
  - The wavetable synth and drum kit, now `SimpleSynth`.
  - The PipeWire output and the streaming player, now `PipeWireAudioOutput` and
    `PcmPlayer`.
  - `SynthInstrumentEntity`, `SynthSoundEnum`, `SynthesizeParamsEntity` and
    `PlaybackParamsEntity`.
- New:
  - `Synth`, the interface both synths implement.
  - `MusicSynth`, holding both sounds.
  - `GeneralMidiInstrumentEnum`, the 128 programs by name.
  - `PcmFormat`.
  - `PcmPlayer.playBuffer`, to play one finished buffer.
  - `SynthInstrumentEntity.offeredFor`, keeping the instruments a part can use.
  - `SynthInstrumentDropdownWidget`.
- Moved from music_transcriber's player and mixer:
  - `MixTrack`, now `MixTrackEntity`. The app's track ids (`mixId`, `drumsId`) stay
    in the app, and `isOn({shown})` is new.
  - `TrackSourceEnum`.
  - `mixFrames`, now `PcmMixer.mix`.
  - The track strip, now `SynthTrackCardWidget`. It takes its name, texts and an
    optional `action` widget from the app.
  - The mixer panel, now `SynthMixerComponent` and `SynthSoundSelectorWidget`. The
    app adds its own options (the sheet's hide switches).
  - `SynthMixerTextsEntity`, for the widgets' texts.
- The source is laid out as `domain/`, `data/` and `ui/`. Imports through the barrel
  file are unchanged.
