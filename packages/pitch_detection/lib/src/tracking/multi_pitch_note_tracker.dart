import 'dart:math' as math;

import '../entities/note_changes_entity.dart';
import '../naming/pitch_class_mapper.dart';

// The notes heard when several sound at once, from the pitches found in
// each window: a note starts once `confirm` windows in a row hold it, and
// ends after `releaseAfter` windows without it. A note sounding holds
// through a pitch up to `holdCents` from it. A note starting within
// `replaceCents` of one sounding ends that one (a voice moving, not a second
// voice: a slide, a shift); 0 lets them sound together.
// It keeps what it has heard so far: one tracker per stream of windows.
class MultiPitchNoteTracker {
  MultiPitchNoteTracker({
    this.confirm = 2,
    this.releaseAfter = 4,
    this.maxCents = 40,
    this.holdCents = 100,
    this.replaceCents = 0,
    this.mapper = const PitchClassMapper(),
  });

  final int confirm;
  final int releaseAfter;
  final double maxCents;
  final double holdCents;
  final double replaceCents;
  final PitchClassMapper mapper;

  final Map<int, int> _silent = {};
  final Map<int, int> _agreeing = {};

  Set<int> get sounding => _silent.keys.toSet();

  NoteChangesEntity next(List<double> frequencies) {
    final held = <int>{};
    final heard = <int>{};
    for (final frequency in frequencies) {
      if (frequency <= 0) {
        continue;
      }
      final holding = _holding(frequency);
      if (holding != null) {
        held.add(holding);
        continue;
      }
      final pitch = mapper.map(frequency);
      final note = pitch.midiNumber;
      if (pitch.centsOffset.abs() <= maxCents && note >= 0 && note <= 127) {
        heard.add(note);
      }
    }

    final started = <int>[];
    final ended = <int>[];
    _agreeing.removeWhere((note, _) => !heard.contains(note));
    for (final note in heard) {
      final agreeing = _agreeing[note] = (_agreeing[note] ?? 0) + 1;
      if (agreeing >= confirm) {
        _agreeing.remove(note);
        if (replaceCents > 0) {
          for (final other in _silent.keys.toList()) {
            if ((other - note).abs() * 100 <= replaceCents) {
              _silent.remove(other);
              held.remove(other);
              ended.add(other);
            }
          }
        }
        _silent[note] = 0;
        held.add(note);
        started.add(note);
      }
    }
    for (final note in _silent.keys.toList()) {
      if (held.contains(note)) {
        _silent[note] = 0;
      } else if ((_silent[note] = _silent[note]! + 1) >= releaseAfter) {
        _silent.remove(note);
        ended.add(note);
      }
    }
    return started.isEmpty && ended.isEmpty
        ? NoteChangesEntity.none
        : NoteChangesEntity(started: started, ended: ended);
  }

  // Lets go of every note sounding.
  NoteChangesEntity release() {
    final ended = _silent.keys.toList();
    _silent.clear();
    _agreeing.clear();
    return NoteChangesEntity(ended: ended);
  }

  // The note sounding this pitch belongs to, if any.
  int? _holding(double frequency) {
    int? best;
    var bestCents = double.infinity;
    for (final note in _silent.keys) {
      final expected = 440 * math.pow(2, (note - 69) / 12);
      final cents = (1200 * math.log(frequency / expected) / math.ln2).abs();
      if (cents <= holdCents && cents < bestCents) {
        best = note;
        bestCents = cents;
      }
    }
    return best;
  }
}
