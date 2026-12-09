import 'package:flutter/foundation.dart';

abstract interface class ScorePlayhead implements Listenable {
  double get seconds;

  bool get playing;

  double get speed;
}
