import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/pcm_format.dart';
import 'records/named_patch_record.dart';

class InstrumentPatchEntity {
  const InstrumentPatchEntity({
    required this.harmonics,
    this.attack = 0.005,
    this.decay = 0.3,
    this.sustain = 0.8,
    this.release = 0.12,
    this.fade = 0,
    this.dullAfter = 0,
    this.vibrato = 0,
    this.gain = 1,
  });

  final List<double> harmonics;
  final double attack;

  final double decay;
  final double sustain;
  final double release;

  final double fade;

  final double dullAfter;

  final double vibrato;
  final double gain;
}

List<double> _saw(int count, [double tilt = 1]) => [
  for (var harmonic = 1; harmonic <= count; harmonic++)
    1 / math.pow(harmonic, tilt),
];
List<double> _square(int count) => [
  for (var harmonic = 1; harmonic <= count; harmonic++)
    harmonic.isOdd ? 1 / harmonic : 0,
];

const _piano = InstrumentPatchEntity(
  harmonics: [1, 0.55, 0.32, 0.22, 0.12, 0.09, 0.05, 0.04, 0.02],
  attack: 0.003,
  decay: 0.08,
  sustain: 0.75,
  fade: 1.6,
  dullAfter: 0.35,
  release: 0.25,
);
const _pluck = InstrumentPatchEntity(
  harmonics: [1, 0.6, 0.45, 0.3, 0.2, 0.15, 0.1, 0.06],
  attack: 0.002,
  decay: 0.05,
  sustain: 0.8,
  fade: 1.1,
  dullAfter: 0.2,
  release: 0.15,
);
const _bowed = InstrumentPatchEntity(
  harmonics: [1, 0.5, 0.33, 0.25, 0.2, 0.16, 0.13, 0.11, 0.09, 0.08],
  attack: 0.09,
  decay: 0.2,
  sustain: 0.9,
  release: 0.2,
  vibrato: 0.12,
  gain: 0.8,
);
const _brass = InstrumentPatchEntity(
  harmonics: [1, 0.9, 0.7, 0.55, 0.42, 0.32, 0.22, 0.15, 0.1],
  attack: 0.04,
  decay: 0.15,
  sustain: 0.8,
  release: 0.12,
  vibrato: 0.05,
  gain: 0.7,
);
const _reed = InstrumentPatchEntity(
  harmonics: [1, 0.75, 0.55, 0.45, 0.32, 0.22, 0.15, 0.1],
  attack: 0.035,
  sustain: 0.85,
  release: 0.1,
  vibrato: 0.08,
  gain: 0.75,
);

final Map<int, NamedPatchRecord> instruments = {
  0: const NamedPatchRecord(name: 'Grand Piano', patch: _piano),
  4: const NamedPatchRecord(
    name: 'Electric Piano',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.15, 0.05, 0.12],
      attack: 0.003,
      decay: 0.1,
      sustain: 0.8,
      fade: 2,
      dullAfter: 0.15,
      release: 0.3,
    ),
  ),
  9: const NamedPatchRecord(
    name: 'Glockenspiel',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0, 0, 0.25, 0, 0, 0, 0, 0, 0.1],
      attack: 0.001,
      decay: 0.02,
      sustain: 0.9,
      fade: 0.6,
      release: 0.4,
      gain: 0.7,
    ),
  ),
  16: const NamedPatchRecord(
    name: 'Organ',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.8, 0.6, 0.5, 0, 0.3, 0, 0.25],
      attack: 0.01,
      sustain: 1,
      release: 0.05,
      gain: 0.6,
    ),
  ),
  19: const NamedPatchRecord(
    name: 'Church Organ',
    patch: InstrumentPatchEntity(
      harmonics: [1, 1, 0.5, 0.6, 0.2, 0.35, 0.1, 0.3, 0, 0.15],
      attack: 0.06,
      sustain: 1,
      release: 0.25,
      gain: 0.5,
    ),
  ),
  24: const NamedPatchRecord(
    name: 'Nylon Guitar',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.45, 0.25, 0.12, 0.07, 0.04],
      attack: 0.003,
      decay: 0.05,
      sustain: 0.8,
      fade: 1.2,
      dullAfter: 0.25,
      release: 0.15,
    ),
  ),
  25: const NamedPatchRecord(name: 'Steel Guitar', patch: _pluck),
  27: const NamedPatchRecord(
    name: 'Clean Electric Guitar',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.5, 0.35, 0.25, 0.18, 0.1, 0.06],
      attack: 0.002,
      decay: 0.08,
      sustain: 0.85,
      fade: 2.2,
      dullAfter: 0.5,
      release: 0.12,
    ),
  ),
  30: NamedPatchRecord(
    name: 'Distortion Guitar',
    patch: InstrumentPatchEntity(
      harmonics: _saw(24, 0.7),
      attack: 0.004,
      sustain: 0.9,
      release: 0.08,
      gain: 0.45,
    ),
  ),
  32: const NamedPatchRecord(
    name: 'Acoustic Bass',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.4, 0.2, 0.1, 0.05],
      attack: 0.004,
      decay: 0.06,
      sustain: 0.85,
      fade: 1,
      dullAfter: 0.25,
      release: 0.1,
      gain: 1.2,
    ),
  ),
  33: const NamedPatchRecord(
    name: 'Electric Bass',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.55, 0.3, 0.18, 0.1, 0.06],
      attack: 0.003,
      decay: 0.08,
      sustain: 0.85,
      fade: 2.5,
      dullAfter: 0.4,
      release: 0.08,
      gain: 1.2,
    ),
  ),
  38: NamedPatchRecord(
    name: 'Synth Bass',
    patch: InstrumentPatchEntity(
      harmonics: _saw(16),
      attack: 0.003,
      decay: 0.25,
      sustain: 0.6,
      release: 0.06,
      gain: 0.9,
    ),
  ),
  40: const NamedPatchRecord(name: 'Violin', patch: _bowed),
  41: const NamedPatchRecord(name: 'Viola', patch: _bowed),
  42: const NamedPatchRecord(name: 'Cello', patch: _bowed),
  43: const NamedPatchRecord(name: 'Contrabass', patch: _bowed),
  46: const NamedPatchRecord(
    name: 'Harp',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.3, 0.12, 0.05],
      attack: 0.002,
      decay: 0.03,
      sustain: 0.9,
      fade: 1.5,
      dullAfter: 0.3,
      release: 0.6,
    ),
  ),
  47: const NamedPatchRecord(
    name: 'Timpani',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.5, 0.25, 0.1],
      attack: 0.002,
      decay: 0.05,
      sustain: 0.8,
      fade: 0.8,
      release: 0.5,
      gain: 1.1,
    ),
  ),
  48: NamedPatchRecord(
    name: 'Strings',
    patch: InstrumentPatchEntity(
      harmonics: _saw(14),
      attack: 0.22,
      sustain: 0.9,
      release: 0.35,
      vibrato: 0.06,
      gain: 0.6,
    ),
  ),
  50: NamedPatchRecord(
    name: 'Synth Strings',
    patch: InstrumentPatchEntity(
      harmonics: _saw(12, 1.3),
      attack: 0.3,
      sustain: 0.9,
      release: 0.45,
      gain: 0.6,
    ),
  ),
  52: const NamedPatchRecord(
    name: 'Choir',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.35, 0.2, 0.08, 0.04],
      attack: 0.18,
      sustain: 0.9,
      release: 0.3,
      vibrato: 0.1,
      gain: 0.8,
    ),
  ),
  55: NamedPatchRecord(
    name: 'Orchestra Hit',
    patch: InstrumentPatchEntity(
      harmonics: _saw(16),
      attack: 0.002,
      decay: 0.05,
      sustain: 0.8,
      fade: 0.25,
      release: 0.15,
      gain: 0.7,
    ),
  ),
  56: const NamedPatchRecord(name: 'Trumpet', patch: _brass),
  57: const NamedPatchRecord(name: 'Trombone', patch: _brass),
  58: const NamedPatchRecord(name: 'Tuba', patch: _brass),
  60: const NamedPatchRecord(
    name: 'French Horn',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.6, 0.35, 0.2, 0.1, 0.05],
      attack: 0.06,
      sustain: 0.85,
      release: 0.18,
      gain: 0.85,
    ),
  ),
  61: const NamedPatchRecord(name: 'Brass Section', patch: _brass),
  65: const NamedPatchRecord(name: 'Alto Sax', patch: _reed),
  66: const NamedPatchRecord(name: 'Tenor Sax', patch: _reed),
  67: const NamedPatchRecord(name: 'Baritone Sax', patch: _reed),
  68: const NamedPatchRecord(
    name: 'Oboe',
    patch: InstrumentPatchEntity(
      harmonics: [0.6, 1, 0.8, 0.5, 0.35, 0.25, 0.15],
      attack: 0.03,
      sustain: 0.85,
      release: 0.08,
      vibrato: 0.06,
      gain: 0.7,
    ),
  ),
  69: const NamedPatchRecord(
    name: 'English Horn',
    patch: InstrumentPatchEntity(
      harmonics: [0.8, 1, 0.6, 0.35, 0.2, 0.1],
      attack: 0.035,
      sustain: 0.85,
      release: 0.1,
      vibrato: 0.06,
      gain: 0.7,
    ),
  ),
  70: const NamedPatchRecord(
    name: 'Bassoon',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.8, 0.6, 0.4, 0.25, 0.15],
      attack: 0.04,
      sustain: 0.85,
      release: 0.1,
      gain: 0.8,
    ),
  ),
  71: NamedPatchRecord(
    name: 'Clarinet',
    patch: InstrumentPatchEntity(
      harmonics: _square(9),
      attack: 0.03,
      sustain: 0.85,
      release: 0.08,
      gain: 0.8,
    ),
  ),
  73: const NamedPatchRecord(
    name: 'Flute',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.25, 0.08, 0.03],
      attack: 0.06,
      sustain: 0.9,
      release: 0.1,
      vibrato: 0.1,
    ),
  ),
  80: NamedPatchRecord(
    name: 'Square Lead',
    patch: InstrumentPatchEntity(
      harmonics: _square(15),
      attack: 0.005,
      sustain: 0.85,
      release: 0.05,
      gain: 0.55,
    ),
  ),
  81: NamedPatchRecord(
    name: 'Saw Lead',
    patch: InstrumentPatchEntity(
      harmonics: _saw(20),
      attack: 0.005,
      sustain: 0.85,
      release: 0.06,
      vibrato: 0.05,
      gain: 0.5,
    ),
  ),
  89: const NamedPatchRecord(
    name: 'Warm Pad',
    patch: InstrumentPatchEntity(
      harmonics: [1, 0.4, 0.2, 0.1, 0.05],
      attack: 0.45,
      sustain: 0.9,
      release: 0.7,
      gain: 0.7,
    ),
  ),
};

InstrumentPatchEntity patchFor(int program) =>
    (instruments[program] ?? instruments[_nearest(program)]!).patch;

int _nearest(int program) => instruments.keys.reduce(
  (a, b) => (a - program).abs() <= (b - program).abs() ? a : b,
);

const sampleRate = pcmSampleRate;
const _tableSize = 2048;

Float32List _table(List<double> harmonics, int maxHarmonic) {
  final table = Float32List(_tableSize);

  final count = math.min(harmonics.length, maxHarmonic);

  for (var harmonic = 1; harmonic <= count; harmonic++) {
    final amplitude = harmonics[harmonic - 1];

    if (amplitude == 0) continue;

    for (var i = 0; i < _tableSize; i++) {
      table[i] += amplitude * math.sin(2 * math.pi * harmonic * i / _tableSize);
    }
  }

  var peak = 0.0;

  for (final value in table) {
    peak = math.max(peak, value.abs());
  }

  if (peak > 0) {
    for (var i = 0; i < _tableSize; i++) {
      table[i] /= peak;
    }
  }

  return table;
}

Int16List synthesize(Float64List notes, int program) {
  final patch = patchFor(program);

  var lastEnd = 0.0;

  for (var i = 1; i < notes.length; i += 3) {
    lastEnd = math.max(lastEnd, notes[i]);
  }

  final frames = ((lastEnd + patch.release + 0.05) * sampleRate).ceil();
  final mix = Float32List(frames);

  final bright = <int, Float32List>{};

  final dull = <int, Float32List>{};

  Float32List tableFor(
    Map<int, Float32List> cache,
    List<double> harmonics,
    int band,
  ) => cache.putIfAbsent(band, () {
    final frequency = 440 * math.pow(2, (band * 12 + 6 - 69) / 12);

    return _table(harmonics, math.max(1, (18000 / frequency).floor()));
  });

  final dullHarmonics = [
    for (var i = 0; i < patch.harmonics.length; i++)
      patch.harmonics[i] / (1 + i * i * 0.8),
  ];

  for (var noteOffset = 0; noteOffset + 2 < notes.length; noteOffset += 3) {
    final start = notes[noteOffset];
    final end = math.max(notes[noteOffset + 1], start + 0.03);

    final midi = notes[noteOffset + 2];
    final band = (midi / 12).floor();
    final hiTable = tableFor(bright, patch.harmonics, band);
    final loTable = patch.dullAfter > 0
        ? tableFor(dull, dullHarmonics, band)
        : hiTable;

    _addNote(
      mix,
      patch,
      start: start,
      end: end,
      midi: midi,
      brightTable: hiTable,
      dullTable: loTable,
    );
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

void _addNote(
  Float32List mix,
  InstrumentPatchEntity patch, {
  required double start,
  required double end,
  required double midi,
  required Float32List brightTable,
  required Float32List dullTable,
}) {
  const level = 0.16;
  final rate = sampleRate.toDouble();
  final baseFrequency = 440 * math.pow(2, (midi - 69) / 12).toDouble();
  final fade = patch.fade > 0
      ? patch.fade * math.pow(2, (60 - midi) / 24).toDouble()
      : 0.0;

  final firstFrame = (start * rate).round();

  final held = ((end - start) * rate).round();
  final total = held + (patch.release * rate).round();

  var phase = 0.0;

  var releaseFrom = 0.0;

  final gain = level * patch.gain;

  final fadeStep = fade > 0 ? math.exp(-1 / (fade * rate)) : 1.0;

  final dullStep = patch.dullAfter > 0
      ? math.exp(-1 / (patch.dullAfter * rate))
      : 1.0;

  var fading = 1.0;

  var brightness = 1.0;

  for (var i = 0; i < total; i++) {
    final frame = firstFrame + i;

    if (frame < 0) continue;

    if (frame >= mix.length) break;

    final seconds = i / rate;

    double envelope;

    if (seconds < patch.attack) {
      envelope = seconds / patch.attack;
    } else if (seconds < patch.attack + patch.decay) {
      envelope =
          1 - (1 - patch.sustain) * (seconds - patch.attack) / patch.decay;
    } else {
      envelope = patch.sustain;
    }

    envelope *= fading;
    fading *= fadeStep;

    if (i < held) {
      releaseFrom = envelope;
    } else {
      envelope = releaseFrom * (1 - (i - held) / (total - held));
    }

    var frequency = baseFrequency;

    if (patch.vibrato > 0 && seconds > 0.25) {
      frequency *=
          1 + patch.vibrato * 0.0578 * math.sin(2 * math.pi * 5.5 * seconds);
    }

    phase += frequency * _tableSize / rate;

    if (phase >= _tableSize) phase -= _tableSize;

    final index = phase.toInt();
    final fraction = phase - index;
    final nextIndex = (index + 1) & (_tableSize - 1);
    var value =
        brightTable[index] +
        (brightTable[nextIndex] - brightTable[index]) * fraction;

    if (!identical(dullTable, brightTable)) {
      final dullValue =
          dullTable[index] +
          (dullTable[nextIndex] - dullTable[index]) * fraction;

      value = dullValue + (value - dullValue) * brightness;
      brightness *= dullStep;
    }

    mix[frame] += value * envelope * gain;
  }
}
