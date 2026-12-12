import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

final _soundFont =
    Platform.environment['SOUNDFONT'] ??
    '../../../music_transcriber/packages/app_assets/assets/resources/'
        'fluid_r3_gm.sf2';

void main() {
  final sampler = SoundFontKeySampler(
    loadSoundFont: () async =>
        ByteData.sublistView(await File(_soundFont).readAsBytes()),
  );
  tearDownAll(sampler.dispose);

  test(
    'given the GM SoundFont '
    'when its instruments are listed '
    'then every bank is offered, drum kits from bank 128',
    () async {
      final instruments = await sampler.instruments();

      expect(
        instruments.where((i) => i.bank == 0 && !i.percussion),
        hasLength(128),
      );
      expect(
        instruments.where((i) => i.percussion).every((i) => i.bank >= 128),
        isTrue,
      );
    },
    skip: !File(_soundFont).existsSync(),
  );

  test(
    'given the GM SoundFont '
    'when a violin and a piano key are sampled '
    'then the violin loops while held and the piano dies away',
    () async {
      final instruments = await sampler.instruments();
      SynthInstrumentEntity of(int program) =>
          instruments.firstWhere((i) => i.bank == 0 && i.program == program);

      final violin = await sampler.keySamples(of(40), lowest: 67, highest: 67);
      final piano = await sampler.keySamples(of(0), lowest: 60, highest: 60);

      expect(violin.single!.loopStart, isNotNull);
      expect(piano.single!.loopStart, isNull);
      expect(piano.single!.samples.any((s) => s.abs() > 0.5), isTrue);
    },
    skip: !File(_soundFont).existsSync(),
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'given the GM SoundFont '
    'when a drawbar organ and a church organ key are sampled '
    'then each carries its own release, the drawbar much shorter',
    () async {
      final instruments = await sampler.instruments();
      SynthInstrumentEntity of(int program) =>
          instruments.firstWhere((i) => i.bank == 0 && i.program == program);

      final drawbar = await sampler.keySamples(of(16), lowest: 60, highest: 60);
      final church = await sampler.keySamples(of(19), lowest: 60, highest: 60);

      expect(drawbar.single!.release, closeTo(0.2, 0.01));
      expect(church.single!.release, closeTo(2.18, 0.01));
    },
    skip: !File(_soundFont).existsSync(),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
