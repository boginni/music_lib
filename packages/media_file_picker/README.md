# media_file_picker

Plays media inside `CustomFilePicker`: every file the player supports gets a play button
under its row, whatever its kind.

It only joins two packages that don't know each other: `feature_custom_file_picker` (from
`feature_support_lib`, next to this repo) and `media_playback_components`.

```dart
CustomFilePicker(
  navigatorKey: navigatorKey,
  texts: pickerTexts,
  plugins: [MediaFilePickerPlugin(player: player, texts: previewTexts)],
);
```

`player` is a `MediaPlayerController`; its engines decide what can be played, and with
what (a SoundFont or the built-in synth). It stops when another folder is opened and when
the picker closes.
