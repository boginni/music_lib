class SongEvent {
  const SongEvent(
    this.frame,
    this.channel,
    this.command,
    this.data1,
    this.data2,
  );

  static const noteOff = 0x80;
  static const noteOn = 0x90;
  static const control = 0xB0;
  static const program = 0xC0;

  static const holdPedal = 0x40;
  static const percussionChannel = 9;

  final int frame;
  final int channel;
  final int command;
  final int data1;
  final int data2;

  bool get startsNote => command == noteOn && data2 > 0;

  bool get endsNote => command == noteOff || (command == noteOn && data2 == 0);
}
