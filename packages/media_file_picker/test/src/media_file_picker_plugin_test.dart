import 'dart:io';

import 'package:feature_custom_file_picker/feature_custom_file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_file_picker/media_file_picker.dart';
import 'package:media_playback_components/media_playback_components.dart';

class _FakeEngine implements MediaEngine {
  final playback = _FakePlayback();

  @override
  bool supports(MediaEntity media) => media.extension == 'mid';

  @override
  Future<MediaPlayback> open(MediaEntity media) async => playback;
}

class _FakePlayback implements MediaPlayback {
  bool closed = false;

  @override
  Duration get length => const Duration(seconds: 10);

  @override
  Future<void> play({
    required Duration from,
    required void Function(Duration position) onPosition,
    required void Function() onEnd,
    required void Function(Object error, StackTrace stack) onError,
  }) async {}

  @override
  void stop() {}

  @override
  void close() => closed = true;
}

class _FakeSource extends LocalFileBrowserSource {
  const _FakeSource();

  @override
  Future<List<FilePlaceEntity>> places() async => const [];

  @override
  Future<bool> folderExists(String path) async => true;

  @override
  Future<List<FileEntryEntity>> list(String folder) async => [
    for (final name in ['a.mid', 'b.txt'])
      FileEntryEntity(path: '$folder/$name', name: name, isFolder: false),
  ];
}

FilePickerTextsEntity _texts(BuildContext context) => FilePickerTextsEntity(
  places: const {},
  open: 'Open',
  save: '',
  selectFolder: '',
  cancel: 'Cancel',
  search: '',
  up: 'Up',
  hiddenFiles: '',
  newFolder: '',
  folderName: '',
  create: '',
  couldNotCreateFolder: '',
  fileName: '',
  replace: '',
  alreadyExists: (name) => name,
  empty: '',
  couldNotOpenFolder: '',
  retry: '',
);

void main() {
  testWidgets(
    'given a folder with a song and a text file '
    'when the song is played and the picker cancelled '
    'then only the song has a button, playing it does not pick it, '
    'and it stops',
    (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final engine = _FakeEngine();
      final store = MediaPlayerStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigator, home: const Scaffold()),
      );
      final picker = CustomFilePicker(
        navigatorKey: navigator,
        texts: _texts,
        source: const _FakeSource(),
        plugins: [
          MediaFilePickerPlugin(
            player: MediaPlayerController(store: store, engines: [engine]),
            texts: (_) => const MediaPreviewTextsEntity(
              play: 'Play',
              pause: 'Pause',
              couldNotPlay: 'Broken',
            ),
          ),
        ],
      );
      final picked = picker.pickFile(
        initialDirectory: Directory.systemTemp.path,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Play'));
      await tester.pump();
      expect(store.playing, isTrue);
      expect(find.byTooltip('Pause'), findsOneWidget);
      final open = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Open'),
      );
      expect(open.onPressed, isNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(await picked, isNull);
      expect(engine.playback.closed, isTrue);
      expect(store.media, isNull);
    },
  );
}
