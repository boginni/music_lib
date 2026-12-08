import 'dart:typed_data';

import 'track_source_enum.dart';

class MixTrackEntity {
  final String id;
  final String name;
  final String? originalUrl;
  // Flat triples: start_s, end_s, midi. null: a recording-only track.
  final Float64List? notes;
  final int? program;
  final TrackSourceEnum source;
  final double volume;
  final bool loading;
  final Map<TrackSourceEnum, Int16List> pcm;
  final double synthSpeed;
  final bool percussion;

  const MixTrackEntity({
    required this.id,
    required this.name,
    this.originalUrl,
    this.notes,
    this.program,
    this.source = TrackSourceEnum.synth,
    this.volume = 0.8,
    this.loading = false,
    this.pcm = const {},
    this.synthSpeed = 1,
    this.percussion = false,
  });

  bool get hasSynth => notes != null;

  bool isOn({bool? shown}) => source != TrackSourceEnum.off && shown != false;

  // Recordings would need time-stretching (and lose quality) to play at
  // another speed, so they go silent; the synth is rendered at the speed.
  Int16List? activePcmAt(double speed) =>
      source == TrackSourceEnum.original && speed != 1 ? null : pcm[source];

  bool silencedAt(double speed) =>
      source == TrackSourceEnum.original && speed != 1 && originalUrl != null;

  MixTrackEntity copyWith({
    int? program,
    TrackSourceEnum? source,
    double? volume,
    bool? loading,
    Map<TrackSourceEnum, Int16List>? pcm,
    double? synthSpeed,
  }) {
    return MixTrackEntity(
      id: id,
      name: name,
      originalUrl: originalUrl,
      notes: notes,
      program: program ?? this.program,
      source: source ?? this.source,
      volume: volume ?? this.volume,
      loading: loading ?? this.loading,
      pcm: pcm ?? this.pcm,
      synthSpeed: synthSpeed ?? this.synthSpeed,
      percussion: percussion,
    );
  }

  MixTrackEntity withPcm(TrackSourceEnum source, Int16List data) =>
      copyWith(pcm: {...pcm, source: data});

  MixTrackEntity withoutPcm(TrackSourceEnum source) =>
      copyWith(pcm: {...pcm}..remove(source));
}
