import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../../fixtures/mixer_texts.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget card) => tester.pumpWidget(
    MaterialApp(home: Scaffold(body: card)),
  );

  testWidgets(
    'given a part with notes and a recording '
    'when the card is shown '
    'then it offers every source, its instrument and the given action',
    (tester) async {
      TrackSourceEnum? source;
      bool? shown;
      await pump(
        tester,
        SynthTrackCardWidget(
          track: MixTrackEntity(
            id: 'violin',
            name: 'Violin',
            notes: Float64List(3),
            program: 40,
            originalUrl: 'violin.wav',
          ),
          name: 'Violin',
          instruments: const [
            SynthInstrumentEntity(program: 0, name: 'Piano'),
            SynthInstrumentEntity(program: 40, name: 'Violin (GM)'),
            SynthInstrumentEntity(program: 0, name: 'Kit', percussion: true),
          ],
          texts: mixerTexts,
          notes: 12,
          shown: true,
          onShow: (value) => shown = value,
          action: const Text('Extra'),
          onSource: (value) => source = value,
          onVolume: (_) {},
          onInstrument: (_) {},
        ),
      );

      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Synth'), findsOneWidget);
      expect(find.text('Original'), findsOneWidget);
      expect(find.text('Violin (GM)'), findsOneWidget);
      expect(find.text('12 notes'), findsOneWidget);
      expect(find.text('Extra'), findsOneWidget);

      await tester.tap(find.text('Original'));
      await tester.tap(find.byKey(const ValueKey('eye-violin')));

      expect(source, TrackSourceEnum.original);
      expect(shown, isFalse);
    },
  );

  testWidgets(
    'given a recording-only track '
    'when the card is shown '
    'then it has no synth source and no instrument',
    (tester) async {
      await pump(
        tester,
        SynthTrackCardWidget(
          track: const MixTrackEntity(
            id: 'mix',
            name: '',
            originalUrl: 'mix.wav',
            source: TrackSourceEnum.off,
          ),
          name: 'Full recording',
          instruments: const [SynthInstrumentEntity(program: 0, name: 'Piano')],
          texts: mixerTexts,
          onSource: (_) {},
          onVolume: (_) {},
          onInstrument: (_) {},
        ),
      );

      expect(find.text('Full recording'), findsOneWidget);
      expect(find.text('Synth'), findsNothing);
      expect(find.byType(SynthInstrumentDropdownWidget), findsNothing);
    },
  );

  testWidgets(
    'given an app with its own sound picker '
    'when the card is shown '
    'then the picker stands where the instrument dropdown would',
    (tester) async {
      await pump(
        tester,
        SynthTrackCardWidget(
          track: MixTrackEntity(
            id: 'violin',
            name: 'Violin',
            notes: Float64List(3),
            program: 40,
          ),
          name: 'Violin',
          instruments: const [
            SynthInstrumentEntity(program: 40, name: 'Violin (GM)'),
          ],
          texts: mixerTexts,
          instrumentPicker: const Text('My sounds'),
          onSource: (_) {},
          onVolume: (_) {},
          onInstrument: (_) {},
        ),
      );

      expect(find.text('My sounds'), findsOneWidget);
      expect(find.byType(SynthInstrumentDropdownWidget), findsNothing);
    },
  );
}
