import 'dart:isolate';

import 'sound_font_preset_record.dart';

final class WorkerReadyRecord {
  const WorkerReadyRecord({
    required this.requests,
    required this.presets,
  });

  final SendPort requests;
  final List<SoundFontPresetRecord> presets;
}
