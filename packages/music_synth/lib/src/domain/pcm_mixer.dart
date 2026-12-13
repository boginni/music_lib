import 'dart:math' as math;
import 'dart:typed_data';

import 'entities/mix_track_entity.dart';

Int16List mixPcm(
  List<MixTrackEntity> tracks,
  int startFrame,
  int endFrame, {
  required double master,
  double speed = 1,
}) {
  final sums = Float32List((endFrame - startFrame) * 2);

  for (final track in tracks) {
    final pcm = track.activePcmAt(speed);

    if (pcm == null || track.volume == 0) {
      continue;
    }

    final gain = track.volume * master;

    final end = math.min(endFrame * 2, pcm.length);

    for (var i = startFrame * 2; i < end; i++) {
      sums[i - startFrame * 2] += pcm[i] * gain;
    }
  }

  final mixed = Int16List(sums.length);

  for (var i = 0; i < sums.length; i++) {
    mixed[i] = sums[i].round().clamp(-32768, 32767);
  }

  return mixed;
}
