import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/src/data/records/bank_program_record.dart';
import 'package:music_synth/src/data/sound_font_preset_format.dart';

Uint8List _chunk(String id, List<int> body) => Uint8List.fromList([
  ...ascii.encode(id),
  ...(ByteData(
    4,
  )..setUint32(0, body.length, Endian.little)).buffer.asUint8List(),
  ...body,
  if (body.length.isOdd) 0,
]);

List<int> _preset(List<int> name, int program, int bank) => [
  ...name,
  ...List.filled(20 - name.length, 0),
  ...(ByteData(4)
        ..setUint16(0, program, Endian.little)
        ..setUint16(2, bank, Endian.little))
      .buffer
      .asUint8List(),
  ...List.filled(14, 0),
];

ByteData _soundFont(List<List<int>> presets) {
  final phdr = _chunk('phdr', [
    for (final preset in presets) ...preset,
    ..._preset(ascii.encode('EOP'), 0, 0),
  ]);
  final pdta = _chunk('LIST', [...ascii.encode('pdta'), ...phdr]);
  final info = _chunk('LIST', [...ascii.encode('INFO')]);
  final riff = _chunk('RIFF', [...ascii.encode('sfbk'), ...info, ...pdta]);
  return ByteData.sublistView(riff);
}

void main() {
  test('given preset names with leftover bytes after their end '
      'when the names are read '
      'then each stops at its first zero byte', () {
    final names = const SoundFontPresetFormat().readNames(
      _soundFont([
        _preset(
          [...ascii.encode('Quintadena 4'), 0, 56, 0, 32, 0, 3, 151],
          73,
          1,
        ),
        _preset([...ascii.encode('Montre 8')], 0, 0),
      ]),
    );

    expect(names, {
      const BankProgramRecord(bank: 1, program: 73): 'Quintadena 4',
      const BankProgramRecord(bank: 0, program: 0): 'Montre 8',
    });
  });

  test('given a preset name with accents, as SoundFonts write them in Latin-1 '
      'when the names are read '
      'then the accents are kept', () {
    final names = const SoundFontPresetFormat().readNames(
      _soundFont([
        _preset(latin1.encode('Tromp. Rom. Récit'), 54, 1),
      ]),
    );

    expect(
      names[const BankProgramRecord(bank: 1, program: 54)],
      'Tromp. Rom. Récit',
    );
  });

  final jeux =
      Platform.environment['ORGAN_SOUNDFONT'] ??
      '${Platform.environment['HOME']}/Downloads/jeux14.sf2';
  test(
    'given the Jeux organ SoundFont '
    'when its names are read '
    'then none holds a control character',
    () {
      final names = const SoundFontPresetFormat().readNames(
        ByteData.sublistView(File(jeux).readAsBytesSync()),
      );

      expect(names, hasLength(204));
      expect(
        names.values.where((n) => n.codeUnits.any((c) => c < 32)),
        isEmpty,
      );
      expect(
        names[const BankProgramRecord(bank: 1, program: 73)],
        'Quintadena 4',
      );
    },
    skip: !File(jeux).existsSync(),
  );
}
