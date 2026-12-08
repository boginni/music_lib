import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

import '../../fakes/fake_synth.dart';

void main() {
  test(
    'given both sounds '
    'then each request and instrument list goes to the sound it names',
    () async {
      final soundFont = FakeSynth('SoundFont piano');
      final simple = FakeSynth('Simple piano');
      final synth = MusicSynth(soundFont, simple);
      final notes = Float64List.fromList([0, 1, 60]);

      await synth.synthesize(SynthesizeParamsEntity(notes: notes, program: 0));
      await synth.synthesize(
        SynthesizeParamsEntity(
          notes: notes,
          program: 0,
          sound: SynthSoundEnum.simple,
        ),
      );

      expect(soundFont.requests, hasLength(1));
      expect(simple.requests, hasLength(1));
      expect(
        (await synth.instruments(SynthSoundEnum.simple)).single.name,
        'Simple piano',
      );
    },
  );

  test(
    'given the simple synth '
    'then it offers instruments and a kit, and renders without a SoundFont',
    () async {
      const synth = SimpleSynth();

      final instruments = await synth.instruments();
      final pcm = await synth.synthesize(
        SynthesizeParamsEntity(
          notes: Float64List.fromList([0, 0.2, 60]),
          program: GeneralMidiInstrumentEnum.violin.program,
          sound: SynthSoundEnum.simple,
        ),
      );

      expect(instruments.where((i) => i.percussion), hasLength(1));
      expect(instruments.where((i) => !i.percussion), isNotEmpty);
      expect(pcm.any((s) => s != 0), isTrue);
    },
  );
}
