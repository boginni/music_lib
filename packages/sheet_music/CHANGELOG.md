## Unreleased

- `ScoreViewOptionsEntity.hiddenStaves` (default none) and `ScoreEntity.withoutStaves`:
  the staves at those indices are left out, whatever their part, such as one staff of
  a grand staff. Changing it lays the score out again, without the parts' fade.
  (Replaces `hiddenClefs`/`withoutClefs`, which a score with both staves in one clef
  couldn't use.)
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
