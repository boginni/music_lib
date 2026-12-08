import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  testWidgets(
    'given the offered instruments '
    'when one is picked '
    'then its program is passed on',
    (tester) async {
      int? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SynthInstrumentDropdownWidget(
              offered: const [
                SynthInstrumentEntity(program: 0, name: 'Piano'),
                SynthInstrumentEntity(program: 40, name: 'Violin'),
              ],
              program: 0,
              hint: 'Instrument',
              onChanged: (p) => picked = p,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Piano'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Violin').last);
      await tester.pumpAndSettle();

      expect(picked, 40);
    },
  );
}
