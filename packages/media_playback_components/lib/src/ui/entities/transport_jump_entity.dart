import 'package:flutter/widgets.dart';

/// What a back or forward button does: seconds on a recording, bars on a sheet.
class TransportJumpEntity {
  const TransportJumpEntity({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
}
