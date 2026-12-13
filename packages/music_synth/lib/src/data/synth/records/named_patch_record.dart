import '../wavetable_synth.dart';

final class NamedPatchRecord {
  const NamedPatchRecord({
    required this.name,
    required this.patch,
  });

  final String name;
  final InstrumentPatchEntity patch;
}
