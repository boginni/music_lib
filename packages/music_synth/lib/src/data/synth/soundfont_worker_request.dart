import 'dart:isolate';

import '../../domain/entities/synth_song_entity.dart';

sealed class SoundFontWorkerParams {
  const SoundFontWorkerParams(this.reply);

  final SendPort? reply;
}

class SynthesizeWorkerParams extends SoundFontWorkerParams {
  const SynthesizeWorkerParams(
    super.reply,
    this.notes,
    this.program, {
    required this.percussion,
  });

  final TransferableTypedData notes;
  final int program;
  final bool percussion;
}

class OpenMidiWorkerParams extends SoundFontWorkerParams {
  const OpenMidiWorkerParams(super.reply, this.bytes);

  final TransferableTypedData bytes;
}

class OpenSongWorkerParams extends SoundFontWorkerParams {
  const OpenSongWorkerParams(super.reply, this.song);

  final SynthSongEntity song;
}

class RenderSongWorkerParams extends SoundFontWorkerParams {
  const RenderSongWorkerParams(super.reply, this.song, this.from, this.to);

  final int song;
  final int from;
  final int to;
}

class CloseSongWorkerParams extends SoundFontWorkerParams {
  const CloseSongWorkerParams(this.song) : super(null);

  final int song;
}
