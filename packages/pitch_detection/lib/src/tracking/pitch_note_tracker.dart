import 'dart:math' as math;

import '../entities/note_change_entity.dart';
import '../naming/pitch_class_mapper.dart';

// The notes heard, from the pitch found in each window of sound (null for
// silence or no clear pitch): a note starts once `confirm` windows in a row
// agree on it, and ends after `releaseAfter` windows of silence (`confirm`
// unless given) or once another note starts. A note sounding holds through
// a pitch up to `holdCents` from it (vibrato, a slide, a bow change), so a
// long note isn't heard as the same note struck again and again. One note
// at a time, as a voice or a bowed string plays.
// It keeps what it has heard so far: one tracker per stream of windows.
class PitchNoteTracker {
  PitchNoteTracker({
    this.confirm = 2,
    int? releaseAfter,
    this.maxCents = 40,
    double? holdCents,
    this.mapper = const PitchClassMapper(),
  }) : releaseAfter = releaseAfter ?? confirm,
       holdCents = holdCents ?? maxCents;

  final int confirm;

  // Windows of silence before the note sounding ends.
  final int releaseAfter;

  // How far from the note sounding a pitch may be and still be that note.
  final double holdCents;

  // Off by more than this from the nearest note, a pitch isn't taken.
  final double maxCents;

  final PitchClassMapper mapper;

  int? _sounding;
  int? _candidate;
  int _agreeing = 0;
  int _silent = 0;

  // The note sounding now.
  int? get sounding => _sounding;

  NoteChangeEntity next(double? frequency) {
    final note = frequency == null ? null : noteOf(frequency);
    if (note == null) {
      _candidate = null;
      _agreeing = 0;
      if (_sounding case final sounding?
          when frequency != null && _holds(frequency, sounding)) {
        _silent = 0;
        return NoteChangeEntity.none;
      }
      if (_sounding == null || ++_silent < releaseAfter) {
        return NoteChangeEntity.none;
      }
      return release();
    }
    _silent = 0;
    if (note == _sounding) {
      _candidate = null;
      _agreeing = 0;
      return NoteChangeEntity.none;
    }
    _agreeing = note == _candidate ? _agreeing + 1 : 1;
    _candidate = note;
    if (_agreeing < confirm) {
      return NoteChangeEntity.none;
    }
    final ended = _sounding;
    _sounding = note;
    _candidate = null;
    _agreeing = 0;
    return NoteChangeEntity(ended: ended, started: note);
  }

  // Lets go of the note sounding.
  NoteChangeEntity release() {
    final sounding = _sounding;
    _sounding = null;
    _silent = 0;
    return NoteChangeEntity(ended: sounding);
  }

  bool _holds(double frequency, int note) {
    if (frequency <= 0) {
      return false;
    }
    final expected = 440 * math.pow(2, (note - 69) / 12);
    final cents = 1200 * math.log(frequency / expected) / math.ln2;
    return cents.abs() <= holdCents;
  }

  // The nearest MIDI note, when the pitch is close enough to it.
  int? noteOf(double frequency) {
    if (frequency <= 0) {
      return null;
    }
    final pitch = mapper.map(frequency);
    final note = pitch.midiNumber;
    if (pitch.centsOffset.abs() > maxCents || note < 0 || note > 127) {
      return null;
    }
    return note;
  }
}
