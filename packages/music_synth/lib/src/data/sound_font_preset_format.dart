import 'dart:convert';
import 'dart:typed_data';

import 'records/bank_program_record.dart';
import 'records/byte_span_record.dart';

/// dart_melty_soundfont drops the zero bytes of a preset's name instead of
/// ending it at the first, so what many fonts leave after it (Jeux 1.4: 181
/// of 204 names) shows up as symbols. These are read again from the file.
class SoundFontPresetFormat {
  const SoundFontPresetFormat();

  static const _record = 38;
  static const _nameLength = 20;

  Map<BankProgramRecord, String> readNames(ByteData data) {
    final names = <BankProgramRecord, String>{};

    final pdta = _findList(data, 12, data.lengthInBytes, 'pdta');

    if (pdta == null) {
      return names;
    }

    final phdr = _findChunk(data, pdta.start, pdta.end, 'phdr');

    if (phdr == null) {
      return names;
    }

    for (
      var offset = phdr.start;
      offset + _record <= phdr.end - _record;
      offset += _record
    ) {
      final bytes = Uint8List.sublistView(data, offset, offset + _nameLength);
      final zero = bytes.indexOf(0);
      final name = latin1
          .decode(zero == -1 ? bytes : bytes.sublist(0, zero))
          .trim();

      final program = data.getUint16(offset + _nameLength, Endian.little);

      final bank = data.getUint16(offset + _nameLength + 2, Endian.little);

      names.putIfAbsent(
        BankProgramRecord(bank: bank, program: program),
        () => name,
      );
    }

    return names;
  }

  ByteSpanRecord? _findList(
    ByteData data,
    int start,
    int end,
    String type,
  ) {
    var offset = start;

    while (offset + 12 <= end) {
      final size = data.getUint32(offset + 4, Endian.little);

      if (_idAt(data, offset) == 'LIST' && _idAt(data, offset + 8) == type) {
        return ByteSpanRecord(start: offset + 12, end: offset + 8 + size);
      }

      offset += 8 + size + (size & 1);
    }

    return null;
  }

  ByteSpanRecord? _findChunk(
    ByteData data,
    int start,
    int end,
    String id,
  ) {
    var offset = start;

    while (offset + 8 <= end) {
      final size = data.getUint32(offset + 4, Endian.little);

      if (_idAt(data, offset) == id) {
        return ByteSpanRecord(start: offset + 8, end: offset + 8 + size);
      }

      offset += 8 + size + (size & 1);
    }

    return null;
  }

  String _idAt(ByteData data, int offset) =>
      String.fromCharCodes(Uint8List.sublistView(data, offset, offset + 4));
}
