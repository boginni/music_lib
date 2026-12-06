import 'package:flutter_test/flutter_test.dart';
import 'package:sheet_music/sheet_music.dart';

void main() {
  test(
    'given a new store '
    'then it is in its initial state',
    () {
      final store = ScoreViewStore();
      expect(store.state, isA<ScoreViewStoreInitialState>());
      expect(store.value, same(store.state));
      store.dispose();
    },
  );

  test(
    'given a store '
    'when a line key is asked for twice '
    'then it is the same key, and other lines get their own',
    () {
      final store = ScoreViewStore();
      expect(store.lineKey(2), same(store.lineKey(2)));
      expect(store.lineKey(0), isNot(same(store.lineKey(1))));
      store.dispose();
    },
  );

  test(
    'given a store '
    'when it is disposed '
    'then its sideways scroll is disposed with it',
    () {
      final store = ScoreViewStore()..dispose();
      expect(() => store.sideways.addListener(() {}), throwsFlutterError);
    },
  );
}
