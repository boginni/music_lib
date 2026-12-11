import 'dart:async';
import 'dart:typed_data';

import 'package:music_synth/music_synth.dart';

// Each sample tells its own place, so a gap or a repeat shows.
class FakeSongRendering implements SongRendering {
  FakeSongRendering(this.frames, {this.gate, this.failsAfter});

  @override
  final int frames;
  final Future<void>? gate;
  final int? failsAfter;

  final asked = <(int, int)>[];

  static int sample(int i) => i % 30000;

  @override
  Future<Int16List> render(int from, int to) async {
    asked.add((from, to));
    await gate;
    if (failsAfter case final after? when asked.length > after) {
      throw StateError('broken');
    }
    return Int16List.fromList([
      for (var i = from * 2; i < to * 2; i++) sample(i),
    ]);
  }

  @override
  void close() {}
}
