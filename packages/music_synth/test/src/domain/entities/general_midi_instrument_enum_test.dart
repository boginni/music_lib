import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test(
    'given the General MIDI names '
    'then each is its program number',
    () {
      expect(GeneralMidiInstrumentEnum.values, hasLength(128));
      expect(GeneralMidiInstrumentEnum.acousticGrandPiano.program, 0);
      expect(GeneralMidiInstrumentEnum.acousticGuitarNylon.program, 24);
      expect(GeneralMidiInstrumentEnum.electricBassFinger.program, 33);
      expect(GeneralMidiInstrumentEnum.violin.program, 40);
      expect(GeneralMidiInstrumentEnum.trumpet.program, 56);
      expect(GeneralMidiInstrumentEnum.flute.program, 73);
      expect(GeneralMidiInstrumentEnum.gunshot.program, 127);
    },
  );
}
