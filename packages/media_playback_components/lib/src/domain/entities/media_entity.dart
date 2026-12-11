class MediaEntity {
  const MediaEntity({required this.path, required this.name});

  static MediaEntity ofPath(String path) =>
      MediaEntity(path: path, name: path.split(RegExp(r'[/\\]')).last);

  final String path;
  final String name;

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  @override
  bool operator ==(Object other) =>
      other is MediaEntity && other.path == path && other.name == name;

  @override
  int get hashCode => Object.hash(path, name);
}
