class PartsTransitionEntity {
  const PartsTransitionEntity({
    required this.parts,
    required this.hiding,
    this.time = 0,
    this.started = false,
  });

  final Set<String> parts;
  final bool hiding;

  final double time;

  final bool started;

  double get gone => hiding ? time : 1 - time;

  static const fadeShare = 0.45;

  static const duration = Duration(milliseconds: 450);

  PartsTransitionEntity copyWith({double? time, bool? started}) {
    return PartsTransitionEntity(
      parts: parts,
      hiding: hiding,
      time: time ?? this.time,
      started: started ?? this.started,
    );
  }
}
