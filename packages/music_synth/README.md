# music_synth

Turns notes into audio and plays it:
- a General MIDI SoundFont, or a light built-in synth;
- the list of instruments each one offers, and a dropdown to pick one;
- PCM streaming to the speakers.

## Play a melody on the piano

```dart
final synth = SoundFontSynth(
  loadSoundFont: () => rootBundle.load('assets/fluid_r3_gm.sf2'),
);
final player = PcmPlayer(const PipeWireAudioOutput());

final pcm = await synth.synthesize(
  SynthesizeParamsEntity(
    // start s, end s, MIDI key: C, E, G
    notes: Float64List.fromList([0, 0.5, 60, 0.5, 1, 64, 1, 1.5, 67]),
    program: GeneralMidiInstrumentEnum.acousticGrandPiano.program,
  ),
);
await player.playBuffer(pcm);
```

Drums: set `percussion: true`. The notes are then General MIDI drum keys, and
`program` is a kit (0 is the standard kit).

## What's in it

**`domain/`**: the pure part.
- `SynthInstrumentEntity` holds a program, a name, and whether it's a drum kit.
  `offeredFor` keeps the ones a part can use.
- `GeneralMidiInstrumentEnum` names the 128 General MIDI programs.
- `MixTrackEntity` is one track of a mix:
  - its notes, its recording, or both;
  - its program, source (`TrackSourceEnum`: off / synth / original) and volume;
  - its rendered PCM.
- `mixPcm` sums the tracks' active sources with their volumes. Recordings go
  silent when played at another speed.
- `SynthesizeParamsEntity`, `SynthSoundEnum` and `PlaybackParamsEntity`.
- `KeySampleEntity`, one held key as mono samples, with the frame it loops back to
  while held. `HeldNoteReader` records one from a render callback: cut once
  silent, looped once steady.
- `GeneralMidiInstrumentEnum.ofName` finds the program a score's instrument name
  stands for (English or Portuguese).
- `pcmSampleRate`, `pcmChannels`: every buffer is interleaved stereo 16-bit PCM at 44.1 kHz.
- The contracts:
  - `Synth` offers `instruments()` and `synthesize(params)`;
  - `KeySampler` offers `instruments()` and `keySamples(instrument, lowest:,
    highest:)`, for a live player that starts each key the moment it is pressed;
  - `AudioOutput` opens an `AudioSink`.
- `MusicSynth` holds both synths and sends each request to the sound it names.

**`data/`**: the implementations.
- `SoundFontSynth` takes the SoundFont's bytes from the app. It's parsed once, in a
  worker isolate, on first use, so keep one instance per app.
- `SimpleSynth` is a small wavetable synth and drum kit in pure Dart. It needs no
  SoundFont and starts instantly.
- `SoundFontKeySampler` and `SimpleKeySampler` (a synth piano) implement
  `KeySampler`. The live player itself (latency, voices, effects) is the app's.
- `PcmPlayer` streams from a `render(from, to)` callback, writing ~120 ms ahead, so
  mixer changes are heard at once. `playBuffer` plays a finished buffer.
- `PipeWireAudioOutput` is the Linux output (`pw-play`). Other platforms implement
  `AudioOutput` with their own player.

**`ui/`**: stateless widgets. They draw what they're given and report events.
- `SynthMixerComponent` is the whole panel. It shows:
  - the sound selector;
  - the app's own `options` widgets;
  - a card per track. Pass only the tracks to show.

  Per track id, it can take a name, color, note count, shown flag and an extra
  `action` widget.
- `SynthTrackCardWidget` is one track. It has:
  - its name, color and note count;
  - an eye toggle;
  - off / synth / original;
  - the instrument dropdown and the volume slider.
- `SynthSoundSelectorWidget` switches between SoundFont and simple synth.
- `SynthInstrumentDropdownWidget` picks an instrument.
- `SynthMixerTextsEntity` holds every text the widgets show. The app fills it from
  its translations.

The state (tracks, sound, instruments) lives in the app's store. The app's controller
renders each track with `Synth.synthesize` and plays the mix with `PcmPlayer.play`,
passing `mixPcm` as `render`.

## The SoundFont

The package doesn't ship one: a General MIDI SoundFont is large (FluidR3_GM is about
140 MB), and each app ships its own. The SoundFont tests read `SOUNDFONT`, or the
transcriber's copy next to this repo, and are skipped when neither exists.
