import 'dart:typed_data';

final class ProgramNotesRecord {
  const ProgramNotesRecord({
    required this.notes,
    required this.program,
  });

  final Float64List notes;
  final int program;
}
