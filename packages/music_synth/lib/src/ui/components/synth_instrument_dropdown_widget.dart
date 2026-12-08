import 'package:flutter/material.dart';

import '../../domain/entities/synth_instrument_entity.dart';

// Picks one of the instruments offered for a part: pass
// SynthInstrumentEntity.offeredFor(all, percussion: ...).
class SynthInstrumentDropdownWidget extends StatelessWidget {
  const SynthInstrumentDropdownWidget({
    super.key,
    required this.offered,
    required this.program,
    required this.hint,
    required this.onChanged,
    this.enabled = true,
  });

  final List<SynthInstrumentEntity> offered;

  // Null shows the hint (no instrument, or one that isn't offered).
  final int? program;
  final String hint;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      isExpanded: true,
      isDense: true,
      value: program,
      hint: Text(hint),
      onChanged: enabled
          ? (program) {
              if (program != null) {
                onChanged(program);
              }
            }
          : null,
      items: [
        for (final i in offered)
          DropdownMenuItem(value: i.program, child: Text(i.name)),
      ],
    );
  }
}
