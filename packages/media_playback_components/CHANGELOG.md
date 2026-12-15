## Unreleased

- No `dart:io`: `MidiSongReader` reads through `platform_io`'s
  `FileSystemDatasource` (optional `files`, this platform's by default), so a
  picked file's `blob:` URL plays on the web.
- First version.
  - `MediaPlayerController` and `MediaPlayerStore`: one player for all the media on
    screen (`toggle`, `pause`, `seek`, `stop`), over the `MediaEngine`s it is given.
  - `SynthMediaEngine`: MIDI files and any format an app reads (`SongReader`), through
    `music_synth`. `RecordingMediaEngine`: mp3, wav, flac, ogg and opus, through SoLoud.
  - `SoLoudAudioOutput`: `music_synth`'s `AudioOutput` through SoLoud.
  - `MediaPreviewView`: a play button and, once playing, the progress.
  - `TransportWidget` and `WaveformPainter`, moved from `music_transcriber`. Texts are
    passed in (`TransportTextsEntity`) and the jump is a class (`TransportJumpEntity`).
