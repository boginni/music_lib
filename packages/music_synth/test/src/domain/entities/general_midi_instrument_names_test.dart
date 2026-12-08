import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test('given instrument names as scores write them '
      'when looked up '
      'then each gets its General MIDI program', () {
    final programs = {
      for (final name in [
        'Piano',
        'Violin',
        'Violino I',
        'Viola',
        'Violoncello',
        'Double Bass',
        'Alto Saxophone',
        'Alto Flute',
        'Flauta',
        'English Horn',
        'Horn in F',
        'Soprano',
        'Acoustic Guitar',
        'Violão',
        'Electric Bass',
        'Bass Clarinet',
      ])
        name: GeneralMidiInstrumentEnum.ofName(name)?.program,
    };

    expect(programs, {
      'Piano': 0,
      'Violin': 40,
      'Violino I': 40,
      'Viola': 41,
      'Violoncello': 42,
      'Double Bass': 43,
      'Alto Saxophone': 65,
      'Alto Flute': 73,
      'Flauta': 73,
      'English Horn': 69,
      'Horn in F': 60,
      'Soprano': 52,
      'Acoustic Guitar': 24,
      'Violão': 24,
      'Electric Bass': 33,
      'Bass Clarinet': 71,
    });
  });

  test('given a name of no known instrument '
      'when looked up '
      'then there is no program', () {
    expect(GeneralMidiInstrumentEnum.ofName('Part 1'), isNull);
  });
}
