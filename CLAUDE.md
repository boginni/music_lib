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
  - **The one exception is playing a MIDI file:** its bytes go straight to the synth
    (`SongSynth.openMidi`), which plays them as they are. No package turns them into a
    score or any other entity an app would use.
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
    The exception is an asset too large to ship twice, such as a SoundFont: the app
    supplies it through a parameter (`SoundFontSynth.loadSoundFont`).
- **Structure,** in three layers, as in `music_synth`:
  - `domain/`: `entities/` (immutable data, value equality where it's compared),
    `contracts/` (interfaces such as `Synth` and `AudioOutput`), and pure logic
    (`mixPcm`). No Flutter widgets, no I/O, unit-tested.
  - `data/`: what implements the contracts and touches I/O or SDKs (isolates,
    `Process`, the SoundFont library).
  - `ui/`: `entities/` (texts and colors the app passes in), `controllers/` (stores
    and `const` controllers), `components/` (stateless widgets and painters), and
    `views/` (the widget an app places).
  - `sheet_music` predates this and still uses the flat `entities/`, `layout/`,
    `controllers/`, `components/`, `views/`; move it over only when asked.
- **Stores hold all state. Controllers are `const` and make every decision.**
  - The store holds all state that affects what the user sees or submits: data,
    options, transitions, and any controller (`ScrollController`, `TextEditingController`,
    `FocusNode`…) or key needed to restore the widget as the user left it. The store
    creates them and disposes them in its `dispose`; views and components keep no
    variables of their own. `ScoreViewStore` holds the sideways `ScrollController` and
    the key per line.
  - A small widget may keep a controller that only animates what the store already
    says. `ScoreView` owns the `AnimationController` that moves parts in and out,
    because the `PartsTransitionEntity` (and its `time`) is in the store, so a view
    built again resumes it from there.
  - Per-item state goes in nested stores: a store (or its success state) holds a list
    of item stores, each with its own fields (an `isExpanded`), and its controller too
    when that matters.
  - When unsure, ask.
  - **A state is a screen, not a variant** (the Cubit pattern, without the package).
    A store with states is `XStore extends ChangeNotifier implements
    ValueListenable<XStoreState>`, with a **sealed** `XStoreState` (in
    `x_store_state.dart`) and a factory constructor per state. Each state is one
    distinct thing the widget shows, paired with its own component: `initial`,
    `loading`, `empty`, `success`, `failure`; no others, though `success` may be a
    sealed class of its own. `ScoreViewStoreState` is `initial` (blank), `empty`
    (every part hidden: `ScoreAllHiddenComponent`), and a success that is `line`
    (`ScoreLineComponent`) or `lines` (`ScoreLinesComponent`).
  - Data lives only in the state where it exists, so nothing is `late` or nullable
    waiting for a load: the layout, transition and collapses are only in `line` /
    `lines` (their shared `ScoreViewStoreSuccessState`). Never split one screen into
    several states that build the same component with small changes (`saving`,
    `editing`, `loadingMore`): that difference is data inside the state (`isSaving`,
    a mode enum) or a nested store. Two states that build the same component are one
    state.
  - **A store with states always starts in `initial`**
    (`XStoreState _state = const XStoreState.initial();`): the widget before the
    controller has acted. Only the controller moves it on (`load()`, `resize()` →
    `line` / `lines` / `empty`).
  - **Plain fields sit next to the states** (MobX-style fields with
    `notifyListeners`, without the package) for what exists whatever the state is:
    `ScoreViewStore`'s options, width, sideways `ScrollController` and line keys. A
    value that only exists once loaded goes in its state instead. A store with a single
    screen has fields only, no sealed state (`ScorePlaybackStore`): don't invent
    `initial` / `success` just to have a pair; add the sealed state when a second
    screen appears. Either way it notifies once per change.
  - A controller has only `final` injected dependencies: no mutable fields, timers or
    subscriptions.
- **Widgets decide nothing:**
  - Components draw exactly what they're given, so any state can be shown, tested or
    rendered as a golden by injecting it.
  - A view holds only the listeners Flutter requires and the animation-only controller
    allowed above. It passes events to its controller and carries out what the
    controller returns.
  - A view with a stateful store switches exhaustively over the state
    (`ValueListenableBuilder`): one component per state, one state per component.
- **Constructors run no logic,** in any class (stores, controllers, entities, layout,
  painters, widgets): they only assign fields and create the objects the class owns in
  field initializers (a store's `ScrollController`). No loading, I/O, subscriptions,
  listeners, `init()` calls, computation or branching, and no `factory` that computes:
  that is a static method (`ScoreLayout.compute`, `ScoreColors.of`). Work starts in an
  explicit method the caller chooses to call (`controller.load()`); a view's listeners
  go in `initState`, which Flutter requires. `analysis_options.yaml` turns
  `prefer_constructors_over_static_methods` off for this.
- **Everything is injectable:** the caller builds stores and controllers and passes
  them in. Anything app-specific (what's playing, colors, text) arrives through an
  interface or a parameter: `ScorePlayhead`, `ScoreColors`, `allHiddenText`.
- **No hard-coded UI text.** Packages have no l10n; the app passes its translated
  strings in.

## Code style

- Follow `analysis_options.yaml`.
- `dart analyze` also runs `architecture_lints` (`../feature_support_lib`, its README
  lists every rule). Code follows them. Known leftovers: contracts and workers
  the lints have no suffix for (`Synth`, `AudioOutput`, `PitchDetector`,
  `SidewaysScrollController`…).
- No comments, except `// BUG:`, `// TODO:` and `// REFACTOR:` for what is to be
  discussed, and `///` before a declaration for what no name can say: a measured
  threshold, a quirk, a workaround.
- Enum types end with `Enum` and live in a file named after them: `ScoreMarkerKindEnum` in
  `score_marker_kind_enum.dart`. Generated code is exempt.
- Small single-purpose classes; split rather than grow.
- Tests mirror `lib/` under `test/src/`, are named `given ... when ... then ...`, and
  use fakes from `test/fakes/` and fixtures from `test/fixtures/`.

## Git

- Branch `main`.
- Commit only when the current request asks for it.
- Once there's a remote, tag releases per package (`sheet_music-v0.1.0`) for the apps'
  git dependencies.
