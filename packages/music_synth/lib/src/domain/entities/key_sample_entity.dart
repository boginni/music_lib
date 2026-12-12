import 'dart:typed_data';

class KeySampleEntity {
  const KeySampleEntity(this.samples, {this.loopStart, this.release});

  final Float32List samples;

  final int? loopStart;

  final double? release;
}
