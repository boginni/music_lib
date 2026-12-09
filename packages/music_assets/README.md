# music_assets

Assets shared by the music packages and apps, bundled so an app needs no setup.

- **Bravura** (`assets/fonts/Bravura.otf`): the SMuFL music font by Steinberg, under
  the SIL Open Font License 1.1 (`assets/fonts/Bravura-OFL.txt`).

```dart
TextStyle(fontFamily: MusicFonts.bravura, package: MusicFonts.package)
```

Glyph code points, boxes and anchors are in the font's SMuFL metadata
(`Bravura.json`); `sheet_music` keeps the ones it draws in `SmuflGlyphEnum`.
