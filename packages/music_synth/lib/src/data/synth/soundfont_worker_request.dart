import 'dart:isolate';

import '../../domain/entities/synth_song_entity.dart';

sealed class SoundFontWorkerRequest {
  const SoundFontWorkerRequest(this.reply);

  final SendPort? reply;
}

class SynthesizeRequest extends SoundFontWorkerRequest {
  const SynthesizeRequest(
    super.reply,
    this.notes,
    this.program, {
    required this.percussion,
  });

  final TransferableTypedData notes;
  final int program;
  final bool percussion;
}

class OpenMidiRequest extends SoundFontWorkerRequest {
  const OpenMidiRequest(super.reply, this.bytes);

  final TransferableTypedData bytes;
}

class OpenSongRequest extends SoundFontWorkerRequest {
  const OpenSongRequest(super.reply, this.song);

  final SynthSongEntity song;
}

class RenderSongRequest extends SoundFontWorkerRequest {
  const RenderSongRequest(super.reply, this.song, this.from, this.to);

  final int song;
  final int from;
  final int to;
}

class CloseSongRequest extends SoundFontWorkerRequest {
  const CloseSongRequest(this.song) : super(null);

  final int song;
}
