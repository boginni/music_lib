import 'package:flutter/material.dart';

class MediaProgressComponent extends StatelessWidget {
  const MediaProgressComponent({
    super.key,
    required this.position,
    required this.length,
    required this.onSeek,
  });

  final Duration position;
  final Duration length;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalMilliseconds = length.inMilliseconds;

    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => onSeek(
                  length *
                      (d.localPosition.dx / constraints.maxWidth).clamp(
                        0.0,
                        1.0,
                      ),
                ),
                child: SizedBox(
                  height: 20,
                  child: Center(
                    child: LinearProgressIndicator(
                      value: totalMilliseconds == 0
                          ? 0
                          : (position.inMilliseconds / totalMilliseconds).clamp(
                              0.0,
                              1.0,
                            ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Text(
          '${_clockText(position)} / ${_clockText(length)}',
          style: theme.textTheme.bodySmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  static String _clockText(Duration position) {
    final seconds = (position.inSeconds % 60).toString().padLeft(2, '0');

    return '${position.inMinutes}:$seconds';
  }
}
