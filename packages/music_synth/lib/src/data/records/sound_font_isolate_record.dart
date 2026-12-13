import 'dart:isolate';

final class SoundFontIsolateRecord {
  const SoundFontIsolateRecord({
    required this.replies,
    required this.bytes,
  });

  final SendPort replies;
  final TransferableTypedData bytes;
}
