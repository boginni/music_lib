import 'package:flutter/material.dart';

import '../../domain/entities/media_entity.dart';
import '../components/media_play_button_component.dart';
import '../components/media_progress_component.dart';
import '../controllers/media_player_controller.dart';
import '../entities/media_preview_texts_entity.dart';

class MediaPreviewView extends StatelessWidget {
  const MediaPreviewView({
    super.key,
    required this.media,
    required this.controller,
    required this.texts,
  });

  final MediaEntity media;
  final MediaPlayerController controller;
  final MediaPreviewTextsEntity texts;

  @override
  Widget build(BuildContext context) {
    final store = controller.store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, child) {
        final mine = store.media == media;

        return Row(
          children: [
            MediaPlayButtonComponent(
              playing: mine && store.playing,
              loading: mine && store.loading,
              failed: mine && store.failure != null,
              texts: texts,
              onPressed: () => controller.toggle(media),
            ),
            if (mine && store.playback != null)
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: store.position,
                  builder: (context, position, child) {
                    return MediaProgressComponent(
                      position: position,
                      length: store.length,
                      onSeek: controller.seek,
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
