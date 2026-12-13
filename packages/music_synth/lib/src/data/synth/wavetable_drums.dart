import 'dart:math' as math;
import 'dart:typed_data';

import 'drum_voice_enum.dart';
import 'wavetable_synth.dart' show sampleRate;

DrumVoiceEnum _voiceOf(int key) => switch (key) {
  35 || 36 => DrumVoiceEnum.kick,
  37 || 38 || 39 || 40 => DrumVoiceEnum.snare,
  41 || 43 || 45 || 47 || 48 || 50 => DrumVoiceEnum.tom,
  42 || 44 => DrumVoiceEnum.closedHat,
  46 => DrumVoiceEnum.openHat,
  49 || 51 || 52 || 53 || 55 || 57 || 59 => DrumVoiceEnum.cymbal,
  _ => DrumVoiceEnum.click,
};

double _seconds(DrumVoiceEnum voice) => switch (voice) {
  DrumVoiceEnum.kick => 0.35,
  DrumVoiceEnum.snare => 0.22,
  DrumVoiceEnum.tom => 0.4,
  DrumVoiceEnum.closedHat => 0.06,
  DrumVoiceEnum.openHat => 0.35,
  DrumVoiceEnum.cymbal => 1.4,
  DrumVoiceEnum.click => 0.08,
};

Int16List synthesizeDrums(Float64List notes) {
  var lastEnd = 0.0;

  for (var i = 0; i + 2 < notes.length; i += 3) {
    lastEnd = math.max(
      lastEnd,
      notes[i] + _seconds(_voiceOf(notes[i + 2].round())),
    );
  }

  final frames = ((lastEnd + 0.05) * sampleRate).ceil();
  final mix = Float32List(frames);

  var seed = 0x2545F491;

  double noise() {
    seed ^= seed << 13;

    seed ^= seed >> 17;

    seed ^= seed << 5;

    seed &= 0xFFFFFFFF;

    return seed / 0x7FFFFFFF - 1;
  }

  for (var i = 0; i + 2 < notes.length; i += 3) {
    final key = notes[i + 2].round();
    final voice = _voiceOf(key);

    final startFrame = (notes[i] * sampleRate).round();

    final length = (_seconds(voice) * sampleRate).round();

    final tomHz = 80.0 + (key - 41) * 12;
    var phase = 0.0;
    var previousNoise = 0.0;

    for (
      var frame = 0;
      frame < length && startFrame + frame < frames;
      frame++
    ) {
      final seconds = frame / sampleRate;
      final decay = math.exp(-seconds / (_seconds(voice) / 5));
      final white = noise();
      final hiss = white - previousNoise;

      previousNoise = white;

      final value = switch (voice) {
        DrumVoiceEnum.kick => () {
          phase += (50 + 90 * math.exp(-seconds * 30)) / sampleRate;

          return math.sin(2 * math.pi * phase) * decay;
        }(),
        DrumVoiceEnum.tom => () {
          phase += tomHz * (1 + 0.5 * math.exp(-seconds * 20)) / sampleRate;

          return math.sin(2 * math.pi * phase) * decay * 0.8;
        }(),
        DrumVoiceEnum.snare => () {
          phase += 185 / sampleRate;

          return (white * 0.6 + math.sin(2 * math.pi * phase) * 0.4) * decay;
        }(),
        DrumVoiceEnum.closedHat || DrumVoiceEnum.openHat => hiss * decay * 0.35,
        DrumVoiceEnum.cymbal => hiss * decay * 0.3,
        DrumVoiceEnum.click => white * decay * 0.3,
      };

      mix[startFrame + frame] += value * 0.7;
    }
  }

  final samples = Int16List(frames * 2);

  for (var i = 0; i < frames; i++) {
    final x = mix[i];
    final sample = (x / (1 + x.abs() * 0.3) * 32767).round().clamp(
      -32768,
      32767,
    );

    samples[i * 2] = sample;
    samples[i * 2 + 1] = sample;
  }

  return samples;
}
