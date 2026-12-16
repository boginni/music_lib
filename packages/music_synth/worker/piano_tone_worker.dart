import 'dart:js_interop';

import 'package:music_synth/src/data/synth/piano_tone_synthesizer.dart';
import 'package:web/web.dart' as web;

/// The synth piano's keys rendered in a Web Worker, as a browser has no
/// isolates: asked `[lowest, highest]`, it answers a Float32Array a key,
/// handed over, not copied. Built into `assets/web/piano_tone_worker.js` by
/// `tool/build_web_workers.sh`.
void main() {
  final scope = globalContext as web.DedicatedWorkerGlobalScope;

  scope.onmessage = (web.MessageEvent event) {
    final range = (event.data! as JSArray<JSNumber>).toDart;
    final tones = const PianoToneSynthesizer().renderRange(
      range[0].toDartInt,
      range[1].toDartInt,
    );

    scope.postMessage(
      <JSFloat32Array>[for (final tone in tones) tone.toJS].toJS,
      <JSArrayBuffer>[for (final tone in tones) tone.buffer.toJS].toJS,
    );
  }.toJS;
}
