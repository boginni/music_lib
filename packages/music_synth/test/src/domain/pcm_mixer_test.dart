import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test(
    'given tracks with volumes '
    'when mixing '
    'then active sources are summed with gains, off ones skipped, and clipped',
    () {
      final a = const MixTrackEntity(id: 'a', name: 'A', volume: 1).withPcm(
        TrackSourceEnum.synth,
        Int16List.fromList([1000, 1000, 30000, 30000]),
      );
      final b = const MixTrackEntity(id: 'b', name: 'B', volume: 0.5).withPcm(
        TrackSourceEnum.synth,
        Int16List.fromList([2000, -2000, 30000, 30000]),
      );
      final off = const MixTrackEntity(
        id: 'c',
        name: 'C',
        source: TrackSourceEnum.off,
      ).withPcm(TrackSourceEnum.original, Int16List.fromList([9, 9, 9, 9]));
      final tracks = [a, b, off];

      expect(PcmMixer.mix(tracks, 0, 2, master: 1), [2000, 0, 32767, 32767]);
      expect(PcmMixer.mix(tracks, 1, 3, master: 1), [32767, 32767, 0, 0]);
    },
  );

  test(
    'given a recording played slower '
    'when mixing '
    'then the recording is silent',
    () {
      final track = const MixTrackEntity(
        id: 'a',
        name: 'A',
        volume: 1,
        source: TrackSourceEnum.original,
      ).withPcm(TrackSourceEnum.original, Int16List.fromList([500, 500]));

      expect(PcmMixer.mix([track], 0, 1, master: 1, speed: 0.5), [0, 0]);
    },
  );
}
