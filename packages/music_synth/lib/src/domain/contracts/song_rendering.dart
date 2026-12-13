import 'dart:typed_data';

abstract interface class SongRendering {
  int get frames;

  /// Going on from where the last call ended is cheap; any other place starts
  /// the synth again there.
  Future<Int16List> render(int startFrame, int endFrame);

  void close();
}
