import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../../fixtures/mixer_texts.dart';

void main() {
  testWidgets(
    'given two tracks '
    'when the mixer is used '
    'then each event names its track',
    (tester) async {
      SynthSoundEnum? sound;
      final volumes = <String, double>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SynthMixerComponent(
                tracks: [
                  MixTrackEntity(id: 'a', name: 'A', notes: Float64List(3)),
                  const MixTrackEntity(id: 'b', name: 'B', originalUrl: 'b'),
                ],
                sound: SynthSoundEnum.soundFont,
                instruments: const [],
                texts: mixerTexts,
                names: const {'b': 'Bass'},
                options: const [Text('Option')],
                onSound: (value) => sound = value,
                onSource: (_, _) {},
                onVolume: (id, volume) => volumes[id] = volume,
                onInstrument: (_, _) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Option'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Bass'), findsOneWidget);

      await tester.tap(find.text('Simple synth'));
      await tester.tap(find.byType(Slider).last);

      expect(sound, SynthSoundEnum.simple);
      expect(volumes.keys, ['b']);
    },
  );

  testWidgets(
    'given tracks with their own sound menus and no whole-mix sound '
    'when the mixer is shown '
    'then each card has its menu and there is no sound switch',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SynthMixerComponent(
                tracks: [
                  MixTrackEntity(id: 'a', name: 'A', notes: Float64List(3)),
                  MixTrackEntity(id: 'b', name: 'B', notes: Float64List(3)),
                ],
                instruments: const [],
                texts: mixerTexts,
                instrumentPickers: const {
                  'a': Text('Menu A'),
                  'b': Text('Menu B'),
                },
                onSource: (_, _) {},
                onVolume: (_, _) {},
                onInstrument: (_, _) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Menu A'), findsOneWidget);
      expect(find.text('Menu B'), findsOneWidget);
      expect(find.text('Simple synth'), findsNothing);
    },
  );
}
