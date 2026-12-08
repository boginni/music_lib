import 'dart:typed_data';

// One key of an instrument held down, for a live player that starts it on a
// key press: mono samples at PcmFormat.sampleRate, scaled together with the
// instrument's other keys (the loudest at 0.9).
class KeySampleEntity {
  const KeySampleEntity(this.samples, {this.loopStart});

  final Float32List samples;

  // The frame the sound loops back to while the key is held, to the end;
  // null for a sound that plays once and dies away.
  final int? loopStart;
}
