import 'dart:convert';
import 'dart:typed_data';

// dart_melty_soundfont drops the zero bytes of a preset's name instead of
// ending it at the first, so what many fonts leave after it (Jeux 1.4: 181
// of 204 names) shows up as symbols. These are read again from the file.
abstract final class SoundFontPresetNames {
  static const _record = 38;
  static const _nameLength = 20;

  static Map<(int, int), String> read(ByteData data) {
    final names = <(int, int), String>{};
    final pdta = _list(data, 12, data.lengthInBytes, 'pdta');
    if (pdta == null) {
      return names;
    }
    final phdr = _chunk(data, pdta.$1, pdta.$2, 'phdr');
    if (phdr == null) {
      return names;
    }
    final (start, end) = phdr;
    for (var at = start; at + _record <= end - _record; at += _record) {
      final bytes = Uint8List.sublistView(data, at, at + _nameLength);
      final zero = bytes.indexOf(0);
      final name = latin1
          .decode(zero == -1 ? bytes : bytes.sublist(0, zero))
          .trim();
      final program = data.getUint16(at + _nameLength, Endian.little);
      final bank = data.getUint16(at + _nameLength + 2, Endian.little);
      names.putIfAbsent((bank, program), () => name);
    }
    return names;
  }

  static (int, int)? _list(ByteData data, int from, int to, String type) {
    var at = from;
    while (at + 12 <= to) {
      final size = data.getUint32(at + 4, Endian.little);
      if (_id(data, at) == 'LIST' && _id(data, at + 8) == type) {
        return (at + 12, at + 8 + size);
      }
      at += 8 + size + (size & 1);
    }
    return null;
  }

  static (int, int)? _chunk(ByteData data, int from, int to, String id) {
    var at = from;
    while (at + 8 <= to) {
      final size = data.getUint32(at + 4, Endian.little);
      if (_id(data, at) == id) {
        return (at + 8, at + 8 + size);
      }
      at += 8 + size + (size & 1);
    }
    return null;
  }

  static String _id(ByteData data, int at) =>
      String.fromCharCodes(Uint8List.sublistView(data, at, at + 4));
}
