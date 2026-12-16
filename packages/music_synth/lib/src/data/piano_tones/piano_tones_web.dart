import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// The synth piano's keys, rendered in a Web Worker (`worker/`), as
/// `compute` on the web runs on the page's one thread and freezes it.
Future<List<Float32List>> renderPianoTones(int lowest, int highest) {
  final worker = web.Worker(
    'assets/packages/music_synth/assets/web/piano_tone_worker.js'.toJS,
  );
  final rendered = Completer<List<Float32List>>();

  worker
    ..onmessage = (web.MessageEvent event) {
      rendered.complete([
        for (final tone in (event.data! as JSArray<JSFloat32Array>).toDart)
          tone.toDart,
      ]);
      worker.terminate();
    }.toJS
    ..onerror = (web.Event event) {
      rendered.completeError(StateError('The synth piano could not render'));
      worker.terminate();
    }.toJS
    ..postMessage([lowest.toJS, highest.toJS].toJS);

  return rendered.future;
}
