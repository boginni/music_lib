# Pending harness fixes

## 0001-state-and-widget-variables

- **Sideways scroll offset after the view leaves the tree.** `ScoreViewStore.sideways`
  now holds the `ScrollController`, but a `ScoreView` built again starts its
  `ScrollPosition` at 0: the controller doesn't keep the offset across positions.
  Keeping it needs the store to remember the last offset (for example a
  `ScrollController` whose `initialScrollOffset` is the offset at `detach`).
- **Apps don't dispose `ScoreViewStore`.** `music_transcriber` (`SheetRoute`) and
  `vaibe_piano` (`the piano route` in `piano_route.dart`) build the store but never call
  `dispose`, so the sideways `ScrollController` it now owns is never disposed. Left to
  each app's session.
- **Not caused by this change, seen while checking consumers:**
  `music_transcriber`'s `home_page_golden_test.dart` fails (home page, no sheet_music).

## 0002-store-states-and-constructors

- **`ScoreViewStore.score` and `timing` are still nullable plain fields.** They arrive
  with `load()`, but the view stays `initial` until the width is known too, so they
  can exist in `initial` or not. The layout, transition and collapses moved into the
  `line` / `lines` states; a stricter split (a `ScoreSourceEntity` carried by the
  states, or a `loaded` state that draws the same blank as `initial`) wasn't worth a
  state that builds the same component. Revisit if a nullable-score bug shows up.
- After merging `main-b` (which brought `ScoreViewOptionsEntity.hiddenStaves`),
  `vaibe_piano` and `music_transcriber` analyze with no errors.
