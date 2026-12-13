import 'package:feature_custom_file_picker/feature_custom_file_picker.dart';
import 'package:flutter/material.dart';
import 'package:media_playback_components/media_playback_components.dart';

class MediaFilePickerPlugin extends FilePickerPlugin {
  const MediaFilePickerPlugin({required this.player, required this.texts});

  final MediaPlayerController player;
  final MediaPreviewTextsEntity Function(BuildContext context) texts;

  /// What played is no longer on screen.
  @override
  Future<void> folderShown(List<FileEntryEntity> entries) async =>
      player.stop();

  @override
  Widget? icon(BuildContext context, FileEntryEntity entry) =>
      _mediaOf(entry) == null
      ? null
      : Icon(
          Icons.audio_file_outlined,
          color: Theme.of(context).colorScheme.primary,
        );

  @override
  Widget? preview(BuildContext context, FileEntryEntity entry) =>
      switch (_mediaOf(entry)) {
        null => null,
        final media => MediaPreviewView(
          media: media,
          controller: player,
          texts: texts(context),
        ),
      };

  @override
  void closed() => player.stop();

  MediaEntity? _mediaOf(FileEntryEntity entry) {
    if (entry.isFolder) {
      return null;
    }

    final media = MediaEntity(path: entry.path, name: entry.name);

    return player.supports(media) ? media : null;
  }
}
