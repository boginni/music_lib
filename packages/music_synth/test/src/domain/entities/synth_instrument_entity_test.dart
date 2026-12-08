import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test(
    'given instruments and kits '
    'then a melodic part is offered the instruments and a drum part the kits',
    () {
      const piano = SynthInstrumentEntity(program: 0, name: 'Piano');
      const kit = SynthInstrumentEntity(
        program: 0,
        name: 'Standard',
        percussion: true,
      );

      expect(
        SynthInstrumentEntity.offeredFor([piano, kit], percussion: false),
        [piano],
      );
      expect(
        SynthInstrumentEntity.offeredFor([piano, kit], percussion: true),
        [kit],
      );
    },
  );
}
