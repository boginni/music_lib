# Vendored: dart_melty_soundfont 2.0.0

From pub.dev (https://github.com/chipweinberger/dart_melty_soundfont), MIT, with
one change so it builds for the web (dart2js):

- `lib/midi_file.dart`: `int minTick = 0x7fffffffffffffff;` is
  `9007199254740991` (2^53 − 1), the largest int JavaScript holds exactly. It
  is only the "nothing found yet" start of a search for the smallest tick.

Its `example/` and logo are left out. Go back to the pub.dev release once one
builds for the web.
