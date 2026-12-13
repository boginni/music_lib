final class ChannelProgramRecord {
  const ChannelProgramRecord({
    required this.channel,
    required this.program,
  });

  final int channel;
  final int program;

  @override
  bool operator ==(Object other) =>
      other is ChannelProgramRecord &&
      other.channel == channel &&
      other.program == program;

  @override
  int get hashCode => Object.hash(channel, program);
}
