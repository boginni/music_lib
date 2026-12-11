import 'dart:typed_data';

import '../domain/contracts/song_rendering.dart';
import '../domain/contracts/song_synth.dart';
import '../domain/contracts/synth.dart';
import '../domain/entities/synth_instrument_entity.dart';
import '../domain/entities/synth_song_entity.dart';
import '../domain/entities/synthesize_params_entity.dart';
import 'synth/soundfont_worker.dart';

class SoundFontSynth implements Synth, SongSynth {
  SoundFontSynth({required this.loadSoundFont});

  final Future<ByteData> Function() loadSoundFont;

  Future<SoundFontWorker>? _worker;

  @override
  Future<List<SynthInstrumentEntity>> instruments() async {
    final worker = await _started();
    return [
      for (final (program, name, percussion) in worker.presets)
        SynthInstrumentEntity(
          program: program,
          name: name,
          percussion: percussion,
        ),
    ];
  }

  @override
  Future<Int16List> synthesize(SynthesizeParamsEntity params) async =>
      (await _started()).synthesize(
        params.notes,
        params.program,
        percussion: params.percussion,
      );

  @override
  Future<SongRendering> openMidi(Uint8List bytes) async {
    final worker = await _started();
    return _SoundFontSong(worker, await worker.openMidi(bytes));
  }

  @override
  Future<SongRendering> openSong(SynthSongEntity song) async {
    final worker = await _started();
    return _SoundFontSong(worker, await worker.openSong(song));
  }

  // Lets go of the SoundFont. Close what plays from it first.
  Future<void> dispose() async {
    final worker = _worker;
    _worker = null;
    try {
      (await worker)?.kill();
    } catch (_) {}
  }

  Future<SoundFontWorker> _started() => _worker ??= _start();

  Future<SoundFontWorker> _start() async {
    try {
      return await SoundFontWorker.spawn(await loadSoundFont());
    } catch (_) {
      _worker = null;
      rethrow;
    }
  }
}

class _SoundFontSong implements SongRendering {
  const _SoundFontSong(this._worker, this._opened);

  final SoundFontWorker _worker;
  final (int, int) _opened;

  @override
  int get frames => _opened.$2;

  @override
  Future<Int16List> render(int from, int to) =>
      _worker.render(_opened.$1, from, to);

  @override
  void close() => _worker.close(_opened.$1);
}
