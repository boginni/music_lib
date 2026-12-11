import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_playback_components/media_playback_components.dart';

import '../../../fakes/fake_media_engine.dart';

void main() {
  const texts = MediaPreviewTextsEntity(
    play: 'Play',
    pause: 'Pause',
    couldNotPlay: 'Broken',
  );

  testWidgets(
    'given two songs in a list '
    'when one is played '
    'then only its row shows the progress, and a click on it seeks',
    (tester) async {
      final engine = FakeMediaEngine();
      final store = MediaPlayerStore();
      addTearDown(store.dispose);
      final player = MediaPlayerController(store: store, engines: [engine]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                for (final name in ['a.mid', 'b.mid'])
                  MediaPreviewView(
                    media: MediaEntity.ofPath('/$name'),
                    controller: player,
                    texts: texts,
                  ),
              ],
            ),
          ),
        ),
      );
      expect(find.byTooltip('Play'), findsNWidgets(2));

      await tester.tap(find.byTooltip('Play').first);
      await tester.pump();
      engine.opened.single.moveTo(const Duration(seconds: 2));
      await tester.pump();

      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byType(MediaProgressComponent), findsOneWidget);
      expect(find.text('0:02 / 0:10'), findsOneWidget);

      await tester.tap(find.byType(LinearProgressIndicator));
      expect(
        engine.opened.single.starts.last.inMilliseconds,
        closeTo(5000, 20),
      );
    },
  );

  testWidgets(
    'given a broken song '
    'when it is played '
    'then its button says it could not be',
    (tester) async {
      final engine = FakeMediaEngine()..failure = 'broken';
      final store = MediaPlayerStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaPreviewView(
              media: MediaEntity.ofPath('/a.mid'),
              controller: MediaPlayerController(
                store: store,
                engines: [engine],
              ),
              texts: texts,
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Play'));
      await tester.pump();

      expect(find.byTooltip('Broken'), findsOneWidget);
    },
  );
}
