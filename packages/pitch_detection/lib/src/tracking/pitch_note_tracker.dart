import 'dart:math' as math;

import '../entities/note_change_entity.dart';
import '../naming/pitch_class_format.dart';

class PitchNoteTracker {
  PitchNoteTracker({
    this.confirm = 2,
    int? releaseAfter,
    this.maxCents = 40,
    double? holdCents,
    this.mapper = const PitchClassFormat(),
  }) : releaseAfter = releaseAfter ?? confirm,
       holdCents = holdCents ?? maxCents;

  final int confirm;

  final int releaseAfter;

  final double holdCents;

  final double maxCents;

  final PitchClassFormat mapper;

  int? _sounding;
  int? _candidate;
  int _agreeing = 0;
  int _silent = 0;

  int? get sounding => _sounding;

  NoteChangeEntity next(double? frequency) {
    final note = frequency == null ? null : noteOf(frequency);

    if (note == null) {
      _candidate = null;
      _agreeing = 0;

      if (_sounding case final sounding?
          when frequency != null && _isSameNote(frequency, sounding)) {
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

  NoteChangeEntity release() {
    final sounding = _sounding;

    _sounding = null;
    _silent = 0;

    return NoteChangeEntity(ended: sounding);
  }

  bool _isSameNote(double frequency, int note) {
    if (frequency <= 0) {
      return false;
    }

    final expectedFrequency = 440 * math.pow(2, (note - 69) / 12);
    final cents = 1200 * math.log(frequency / expectedFrequency) / math.ln2;

    return cents.abs() <= holdCents;
  }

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
