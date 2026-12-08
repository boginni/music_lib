import 'dart:math';
import 'dart:typed_data';

Uint8List sinePcm16(
  double frequency, {
  int sampleRate = 44100,
  int sampleCount = 4096,
  double amplitude = 0.5,
}) {
  final bytes = ByteData(sampleCount * 2);

  for (var i = 0; i < sampleCount; i++) {
    final value = amplitude * sin(2 * pi * frequency * i / sampleRate);
    bytes.setInt16(i * 2, (value * 32767).round(), Endian.little);
  }

  return bytes.buffer.asUint8List();
}
