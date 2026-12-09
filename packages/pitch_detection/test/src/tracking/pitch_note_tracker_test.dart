import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detection/pitch_detection.dart';

void main() {
  const a4 = 440.0;
  const b4 = 493.88;

  List<String> heard(PitchNoteTracker tracker, List<double?> windows) => [
    for (final frequency in windows)
      if (tracker.next(frequency) case final change when !change.isNone) ...[
        if (change.ended case final ended?) '-$ended',
        if (change.started case final started?) '+$started',
      ],
  ];

  test('given a pitch held '
      'when two windows agree, then silence comes twice '
      'then the note starts and ends', () {
    final tracker = PitchNoteTracker();

    expect(heard(tracker, [a4]), isEmpty);
    expect(heard(tracker, [a4, a4, a4]), ['+69']);
    expect(heard(tracker, [null]), isEmpty);
    expect(heard(tracker, [null]), ['-69']);
  });

  test('given a note sounding '
      'when another is heard twice '
      'then the first is let go as the second starts', () {
    final tracker = PitchNoteTracker();
    heard(tracker, [a4, a4]);

    expect(tracker.next(b4), NoteChangeEntity.none);
    expect(tracker.next(b4), const NoteChangeEntity(ended: 69, started: 71));
  });

  test('given a note sounding '
      'when one window of noise or silence comes between '
      'then it keeps sounding', () {
    final tracker = PitchNoteTracker();
    heard(tracker, [a4, a4]);

    expect(heard(tracker, [b4, a4, null, a4]), isEmpty);
    expect(tracker.sounding, 69);
  });

  test('given a note sounding '
      'when it is released '
      'then it ends, and releasing again ends nothing', () {
    final tracker = PitchNoteTracker();
    heard(tracker, [a4, a4]);

    expect(tracker.release(), const NoteChangeEntity(ended: 69));
    expect(tracker.release().isNone, isTrue);
  });

  test('given a pitch between two notes '
      'when heard '
      'then it is taken for neither', () {
    final tracker = PitchNoteTracker();

    expect(tracker.noteOf(452.9), isNull);
    expect(tracker.noteOf(441), 69);
  });

  test('given one long A held, with short dropouts and vibrato '
      'when it waits longer before letting go and holds near the note '
      'then it is heard as one note, not struck again and again', () {
    final tracker = PitchNoteTracker(releaseAfter: 4, holdCents: 100);

    const wide = 452.9;

    expect(
      heard(tracker, [
        a4,
        a4,
        null,
        null,
        a4,
        a4,
        wide,
        wide,
        a4,
        null,
        null,
        null,
        a4,
      ]),
      ['+69'],
    );
    expect(heard(tracker, [null, null, null, null]), ['-69']);
    expect(heard(tracker, [a4, a4]), ['+69']);
  });

  test('given the defaults '
      'when a held A drops out for two windows '
      'then it ends and starts again, as before', () {
    final tracker = PitchNoteTracker();

    expect(heard(tracker, [a4, a4, null, null, a4, a4]), [
      '+69',
      '-69',
      '+69',
    ]);
  });
}
