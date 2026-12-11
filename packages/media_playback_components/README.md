# media_playback_components

One player for every kind of media, and the widgets to show it.

```dart
final player = MediaPlayerController(
  store: MediaPlayerStore(),
  engines: [
    SynthMediaEngine(
      synth: () async => soundFontSynth, // or const SimpleSongSynth()
      player: SongPlayer(PcmPlayer(const PipeWireAudioOutput())),
      readers: const [MidiSongReader()],
    ),
    RecordingMediaEngine(SoLoud.instance),
  ],
);

MediaPreviewView(
  media: MediaEntity.ofPath('/music/song.mid'),
  controller: player,
  texts: texts,
);
```

- **Quick to start:** a song is rendered while it plays, a few seconds ahead, so its
  length doesn't matter. Only the SoundFont, loaded at the first song, takes a moment.
- **An app's own formats:** write a `SongReader` in the app's data layer that builds a
  `SynthSongEntity` from the file. This package never reads them. MIDI files are the
  exception: their bytes go straight to the synth.
- **Another kind of media:** implement `MediaEngine`.
- Call `player.stop()` when what showed the player closes.
- **Outputs:** `PipeWireAudioOutput` (Linux, needs `pw-play`) or `SoLoudAudioOutput`
  (everywhere, and where the app already plays through SoLoud).
