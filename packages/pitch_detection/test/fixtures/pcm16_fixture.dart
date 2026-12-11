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

Uint8List tonePcm16(
  double frequency,
  List<double> harmonics, {
  int sampleRate = 44100,
  int sampleCount = 2048,
  double noise = 0,
  int seed = 1,
}) {
  final random = Random(seed);
  final bytes = ByteData(sampleCount * 2);

  for (var i = 0; i < sampleCount; i++) {
    var value = 0.0;
    for (final (h, amplitude) in harmonics.indexed) {
      value += amplitude * sin(2 * pi * frequency * (h + 1) * i / sampleRate);
    }
    value += noise * (random.nextDouble() * 2 - 1);
    bytes.setInt16(
      i * 2,
      (value.clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }

  return bytes.buffer.asUint8List();
}

// Notes sounding together (MIDI numbers), each with the same partials.
Uint8List chordPcm16(
  List<int> notes,
  List<double> harmonics, {
  int sampleRate = 44100,
  int sampleCount = 4096,
  double noise = 0,
  int seed = 1,
}) {
  final random = Random(seed);
  final bytes = ByteData(sampleCount * 2);

  for (var i = 0; i < sampleCount; i++) {
    var value = 0.0;
    for (final note in notes) {
      final frequency = 440 * pow(2, (note - 69) / 12);
      for (final (h, amplitude) in harmonics.indexed) {
        value +=
            amplitude /
            notes.length *
            sin(2 * pi * frequency * (h + 1) * i / sampleRate + note * h);
      }
    }
    value += noise * (random.nextDouble() * 2 - 1);
    bytes.setInt16(
      i * 2,
      (value.clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }

  return bytes.buffer.asUint8List();
}
