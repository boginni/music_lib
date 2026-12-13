import 'dart:typed_data';

class SynthSongTrackEntity {
  const SynthSongTrackEntity({
    required this.notes,
    this.program = 0,
    this.percussion = false,
  });

  /// Flat: start_s, end_s, midi, start_s, ... as in SynthesizeParamsEntity.
  final Float64List notes;
  final int program;
  final bool percussion;
}
