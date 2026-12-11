import 'dart:typed_data';

// One track at 480 ticks a beat and 120 bpm: 960 ticks are a second. Each
// event is (ticks since the last one, its bytes).
Uint8List midiFixture(List<(int, List<int>)> events) {
  final track = <int>[
    for (final (ticks, bytes) in events) ...[..._length(ticks), ...bytes],
    ..._length(0),
    0xFF,
    0x2F,
    0x00,
  ];
  return Uint8List.fromList([
    ...'MThd'.codeUnits,
    ...[0, 0, 0, 6, 0, 0, 0, 1, 480 >> 8, 480 & 0xFF],
    ...'MTrk'.codeUnits,
    for (final shift in [24, 16, 8, 0]) (track.length >> shift) & 0xFF,
    ...track,
  ]);
}

List<int> _length(int value) => [
  for (var shift = 21; shift > 0; shift -= 7)
    if (value >> shift > 0) ((value >> shift) & 0x7F) | 0x80,
  value & 0x7F,
];

final twoNotesMidiFixture = midiFixture([
  (0, [0xC0, 40]),
  (0, [0x90, 60, 90]),
  (960, [0x80, 60, 0]),
  (0, [0x90, 64, 90]),
  (960, [0x90, 64, 0]),
]);
