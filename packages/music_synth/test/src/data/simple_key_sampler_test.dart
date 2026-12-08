import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test(
    'given the synth piano '
    'when three keys are sampled '
    'then each dies away, the low one longest, none louder than 0.9',
    () async {
      const sampler = SimpleKeySampler();

      final keys = await sampler.keySamples(
        SimpleKeySampler.piano,
        lowest: 21,
        highest: 23,
      );

      expect(keys, hasLength(3));
      expect(keys.every((k) => k!.loopStart == null), isTrue);
      expect(
        keys.first!.samples.length,
        greaterThan(keys.last!.samples.length),
      );
      for (final key in keys) {
        expect(key!.samples.every((s) => s.abs() <= 0.9 + 1e-6), isTrue);
      }
    },
  );

  test('given an instrument it does not offer '
      'when sampled '
      'then it refuses', () async {
    const sampler = SimpleKeySampler();

    expect(
      sampler.keySamples(
        const SynthInstrumentEntity(program: 40, name: 'Violin'),
        lowest: 60,
        highest: 60,
      ),
      throwsArgumentError,
    );
  });
}
