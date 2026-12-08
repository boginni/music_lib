import 'package:flutter_test/flutter_test.dart';
import 'package:music_synth/music_synth.dart';

void main() {
  test(
    'given a track '
    'when asked whether it is on '
    'then it is unless it is off or hidden',
    () {
      const track = MixTrackEntity(id: 'a', name: 'A');

      expect(track.isOn(), isTrue);
      expect(track.isOn(shown: true), isTrue);
      expect(track.isOn(shown: false), isFalse);
      expect(track.copyWith(source: TrackSourceEnum.off).isOn(), isFalse);
    },
  );
}
