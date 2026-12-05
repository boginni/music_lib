# CLAUDE.md

Rules for changing this repository: Flutter packages shared by the music apps. See
`README.md` for the list of packages and how apps depend on them.

## What belongs here

Code that more than one app uses, or is about to: music (scores, timing, note names,
sound), and the infrastructure the apps share.
- **App code stays in the apps:** strings, assets, themes, business rules, server
  formats.
- **A package never parses an app's formats.** Each app builds the package's entities
  in its own data layer (server JSON, MusicXML, MIDI).
- **Moving something in here:** move it, don't copy it. The app then depends on this
  repo, and its old copy is deleted in the same change.
- **Changing something:** change it here, never in an app's copy. If an app needs
  something different, the package grows to support it (an injected interface, an
  option), and that app's code stays out of it.

## The consumers come first

The apps that use these packages:
- `../music_transcriber`
- `../vaibe_piano`
- `../violin_app`

A change here can break any of them, so:
- **After changing a package's API,** run `flutter analyze` (and the tests that touch
  it) in every app that depends on it. Report what broke. Don't fix an app unasked:
  another session may be working in it.
- **Name each API change in the package's `CHANGELOG.md`,** so an app's session knows
  what moved.
- **Prefer adding over changing.** A new option or interface keeps the apps building;
  renaming or removing breaks them all at once.

## Package rules

- **Exportable as is:**
  - Each package has its own `pubspec.yaml` (`resolution: workspace`), `README.md`,
    `CHANGELOG.md`, `LICENSE` and barrel file `lib/<package>.dart`.
  - A package never imports an app, or another package's `lib/src`.
  - It bundles the assets it needs (fonts included), so apps need no setup.
- **Structure,** as in `sheet_music`:
  - `entities/`: immutable data, value equality where it's compared.
  - `layout/` or other pure logic: no Flutter widgets, unit-tested.
  - `controllers/`: stores and `const` controllers.
  - `components/`: stateless widgets and painters.
  - `views/`: the widget an app places.
- **Stores hold all state. Controllers are `const` and make every decision.**
  - Use sealed states only when they are different screens (loading, failure, success).
    When every "state" would draw the same widget, the store holds plain fields and
    notifies once per change.
  - A controller has only `final` injected dependencies: no mutable fields, timers or
    subscriptions.
- **Widgets decide nothing:**
  - Components draw exactly what they're given, so any state can be shown, tested or
    rendered as a golden by injecting it.
  - A view holds only plumbing Flutter requires (animation and scroll controllers,
    keys). It passes events to its controller and carries out what the controller
    returns.
- **Everything is injectable:** the caller builds stores and controllers and passes
  them in. Anything app-specific (what's playing, colors, text) arrives through an
  interface or a parameter: `ScorePlayhead`, `ScoreColors`, `allHiddenText`.
- **No hard-coded UI text.** Packages have no l10n; the app passes its translated
  strings in.

## Code style

- Follow `analysis_options.yaml`.
- No `///` doc comments or explanatory comments, except for something truly
  non-obvious: a measured threshold, a quirk, a workaround.
- Small single-purpose classes; split rather than grow.
- Tests mirror `lib/` under `test/src/`, are named `given ... when ... then ...`, and
  use fakes from `test/fakes/` and fixtures from `test/fixtures/`.

## Git

- Branch `main`.
- Commit only when the current request asks for it.
- Once there's a remote, tag releases per package (`sheet_music-v0.1.0`) for the apps'
  git dependencies.
