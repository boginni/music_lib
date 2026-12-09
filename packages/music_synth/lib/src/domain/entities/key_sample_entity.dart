import 'dart:typed_data';

class KeySampleEntity {
  const KeySampleEntity(this.samples, {this.loopStart});

  final Float32List samples;

  final int? loopStart;
}
