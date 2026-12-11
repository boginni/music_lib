import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

void main() {
  const c4 = 261.63;
  const e4 = 329.63;
  const g4 = 392.0;

  List<String> heard(
    MultiPitchNoteTracker tracker,
    List<List<double>> windows,
  ) => [
    for (final frequencies in windows)
      if (tracker.next(frequencies) case final change when !change.isEmpty) ...[
        for (final note in change.ended) '-$note',
        for (final note in change.started) '+$note',
      ],
  ];

  test('given a chord held '
      'when two windows agree '
      'then each of its notes starts', () {
    final tracker = MultiPitchNoteTracker();

    expect(
      heard(tracker, [
        [c4, e4, g4],
        [c4, e4, g4],
      ]),
      ['+60', '+64', '+67'],
    );
    expect(tracker.sounding, {60, 64, 67});
  });

  test('given a chord sounding '
      'when one note stops for as long as the release '
      'then only that note ends', () {
    final tracker = MultiPitchNoteTracker(releaseAfter: 2);
    heard(tracker, [
      [c4, g4],
      [c4, g4],
    ]);

    expect(
      heard(tracker, [
        [c4],
        [c4],
      ]),
      ['-67'],
    );
    expect(tracker.sounding, {60});
  });

  test('given a note sounding '
      'when it is missed for fewer windows than the release '
      'then it holds', () {
    final tracker = MultiPitchNoteTracker(releaseAfter: 3);
    heard(tracker, [
      [c4],
      [c4],
    ]);

    expect(
      heard(tracker, [
        [],
        [],
        [c4],
      ]),
      isEmpty,
    );
  });

  test('given a note sounding '
      'when its pitch drifts by most of a semitone '
      'then it holds rather than a new note starting', () {
    final tracker = MultiPitchNoteTracker();
    heard(tracker, [
      [c4],
      [c4],
    ]);

    expect(
      heard(tracker, [
        [c4 * 1.05],
        [c4 * 1.05],
      ]),
      isEmpty,
    );
  });

  test('given a note heard in one window only '
      'when the next does not hold it '
      'then it never starts', () {
    final tracker = MultiPitchNoteTracker();

    expect(
      heard(tracker, [
        [c4, e4],
        [c4],
      ]),
      ['+60'],
    );
  });

  test('given a voice that may move '
      'when a note starts close to one sounding '
      'then that one ends as the new one starts', () {
    final tracker = MultiPitchNoteTracker(replaceCents: 200);
    heard(tracker, [
      [c4],
      [c4],
    ]);

    expect(
      heard(tracker, [
        [293.66],
        [293.66],
      ]),
      ['-60', '+62'],
    );
  });

  test('given notes sounding '
      'when released '
      'then every one ends', () {
    final tracker = MultiPitchNoteTracker();
    heard(tracker, [
      [c4, g4],
      [c4, g4],
    ]);

    expect(tracker.release().ended, unorderedEquals([60, 67]));
    expect(tracker.sounding, isEmpty);
  });
}
