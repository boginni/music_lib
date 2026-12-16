#!/bin/sh
# Compiles the Web Workers into the package's assets. Run after changing
# worker/ or what it renders (lib/src/data/synth/piano_tone_synthesizer.dart).
set -e
cd "$(dirname "$0")/.."
dart compile js -O2 --no-source-maps -o assets/web/piano_tone_worker.js \
  worker/piano_tone_worker.dart
rm -f assets/web/piano_tone_worker.js.deps
