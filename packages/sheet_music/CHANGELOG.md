## Unreleased

- Breaking: `ScoreViewStoreState.allHidden` is `empty` (`ScoreViewStoreEmptyState`),
  `ScoreViewStoreLaidOutState` is `ScoreViewStoreSuccessState`, `NameBand` is
  `NameBandLayout`, `Spacing` and `Engraving` are the constants `spacing` and
  `engraving`, and an `ElementLayout` no longer changes once laid out.
- Breaking: records are now classes, with the same fields: a trace's `points`
  (`ScoreTracePointRecord`), a collapse's `bands` (`VerticalBandRecord`) and
  `SystemLayout.slots` (`CursorSlotRecord`).
- Added `followTheme` to `ScoreColors.of` and `sheetScheme`: with a light
  theme, white paper (`sheetLightPaper`) and black ink and lines
  (`sheetLightInk`), the playhead and parts in light colors
  (`partColor`'s new `brightness`). Off by default: the paper stays black.
- Added `ClefEnum.alto`, the C clef on the middle line (the viola's), drawn
  with Bravura's `cClef`.
- Added `ScoreTraceEntity.dots`: each point of a trace drawn as a soft dot
  (fading out at its rim), with nothing joining them. Off by default.
- Scores that grow while shown (writing notes in, a procedural play mode):
  - `ScoreViewController.update(score, {timing})` lays out a changed score in
    place: width, options, part transitions and the followed line are kept, and
    the playhead is not reset (unlike `load`).
  - `ScoreEntity.withElement(staff, element)` returns the score with the element
    in its bar, in time order, growing `bars` and the staff's measures to hold it.
  - `ScoreViewOptionsEntity.trailingBars` (default 0) adds that many blank bars
    after the score, and `fillWithBlankBars` (default false) fills the last line
    with blank bars (on one line: up to the view's width). Blank bars draw no rest,
    and the playhead runs through them. `ScoreLayout.compute` takes the same two.
  - A score with no bars is laid out as one line with its staves (it used to have
    no lines, which broke the one-line view).
- Engraved with the Bravura SMuFL font (replaces Noto Music): clefs, noteheads,
  flags, rests, accidentals, time signatures and the brace are font glyphs placed
  by Bravura's metadata (stem anchors, glyph boxes), laid out once and cached per
  painter. Ties are filled tapered curves at SMuFL thickness; stems, ledger and
  staff lines use Bravura's engraving thicknesses. No API change; the drawing
  changes, so apps' goldens of the score need updating. The font comes from the new
  `music_assets` package, a dependency of `sheet_music`; `sheet_music` bundles no
  fonts of its own.
- `ScoreTraceEntity`, `ScoreTraceStore` and `ScoreView.traces` (default none): strokes
  drawn over the notes as they are played, through time, at the note's height and
  bent up or down by its cents (a semitone per `semitone` staff spaces), on the
  staff of `part` where the note sits best, in `color` or else the part's
  color (the sounding color without a part). The store repaints them without
  building the sheet again. `ScoreLayout.tracePaths`, `traceStaff` and
  `traceDiatonic` place them: each point at the head of the note nearest its
  pitch, bent from it by its cents, so a stroke can run through several notes;
  or, with `placement: ScoreTracePlacementEnum.pitch`, at the pitch itself,
  linear between the notes' places (`tracePosition`). `smooth: false` joins the
  points with straight lines instead of a curve. A stroke is drawn as a smooth curve (Catmull-Rom)
  through its points.
- **Breaking:** enums end with `Enum`, each in its own file: `ClefEntity` →
  `ClefEnum`, `TieEntity` → `TieEnum`, `ScoreMarkerKind` → `ScoreMarkerKindEnum`.
  Values are unchanged; all are still exported from `sheet_music.dart`.
- `ScoreViewStore.sideways` remembers where it was scrolled: a `ScoreView` built again
  on the same store starts the single line there instead of at the start.
- `ScoreViewOptionsEntity.hiddenStaves` (default none) and `ScoreEntity.withoutStaves`:
  the staves at those indices are left out, whatever their part, such as one staff of
  a grand staff. Changing it lays the score out again, without the parts' fade.
  (Replaces `hiddenClefs`/`withoutClefs`, which a score with both staves in one clef
  couldn't use.)
- **Breaking:** `ScoreViewStore` has a sealed `ScoreViewStoreState` (`state`, also its
  `value` as a `ValueListenable`): `ScoreViewStoreInitialState`,
  `ScoreViewStoreAllHiddenState`, `ScoreViewStoreLineState` and
  `ScoreViewStoreLinesState` (both `ScoreViewStoreLaidOutState`, with `layout`,
  `transition`, `collapses` and `collapseOf`). It starts in `initial`. Removed from the
  store: `layout`, `transition`, `collapses`, `collapseOf`, `allHidden`, and
  `update`'s `layout` / `transition` / `collapses` (it takes `state`). `score`,
  `timing`, `options`, `width` and `laidOutWithout` stay. No app reads the removed
  getters.
- `ScoreLayout.compute` and `ScoreColors.of` are static methods instead of factory
  constructors. Calls read the same.
- `ScoreViewStore.sideways` and `ScoreViewStore.lineKey`: the sideways `ScrollController`
  and the key per line moved from `ScoreView` into the store, which creates them and
  disposes the controller in `dispose`. Apps should dispose `ScoreViewStore` with
  their route. Nothing else changes for callers.
- `ScoreView` built again in the middle of a part transition resumes it from the
  store's `PartsTransitionEntity.time` instead of leaving it stuck.
- `ScoreNoteEntity.fingering` (default null) and `withFingering`: the finger that
  plays a note, drawn beside it on the side away from the other staff of a grand staff.
  `SystemLayout.fingerBands` says where; staves with fingering get room for it.
- Note names and fingering sit on one row per staff on a line, so they read across;
  only a note far out from the staff (past 4.5 staff spaces) keeps them beside it.
- `ScoreViewOptionsEntity.fingering` and `ScoreLayout.compute(fingering:)` (default
  true): false lays out and draws the score as if it had no fingering.
- `ScoreMarkerEntity` (with `ScoreMarkerKind`): fixed cursors besides the playhead, in
  any color, such as a loop's start and end. `ScoreView`, `ScoreLinesComponent`,
  `ScoreLineComponent` and `ScoreSystemComponent` take `markers` (default none).
- `ScoreLayout.markerX`: where a marker is drawn on a line, just before the notes at
  its time (a start) or just after them (an end).

## 0.0.1

- Lifted from music_transcriber's sheet screen.
  - Moved in: `ScoreEntity`, `TimingEntity`, `ScoreLayout`, `ScoreColors` and `noteName`.
- Split into a store, a controller, components and a view:
  - `ScoreViewStore` and `ScorePlaybackStore` hold the state.
  - `ScoreViewController` decides layout, part transitions, lit notes, follow and
    seek.
  - The components and painters only draw.
  - `ScoreView` wires them.
- New entities:
  - `ScoreViewOptionsEntity`
  - `PartsTransitionEntity`
  - `CollapseEntity`
  - `NoteMarkEntity`
  - `PlaybackFrameEntity`
  - `ScrollTargetEntity`
- `ScorePlayhead` replaces the app's player store as what the view follows.
- Noto Music is bundled.
- `TimingEntity.bpmAt` and `speedFor`: the tempo at a speed in whole BPM, and the speed for a BPM (its own rounded tempo is exactly 1).
