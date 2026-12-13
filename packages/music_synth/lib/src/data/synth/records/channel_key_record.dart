final class ChannelKeyRecord {
  const ChannelKeyRecord({
    required this.channel,
    required this.key,
  });

  final int channel;
  final int key;

  @override
  bool operator ==(Object other) =>
      other is ChannelKeyRecord && other.channel == channel && other.key == key;

  @override
  int get hashCode => Object.hash(channel, key);
}
