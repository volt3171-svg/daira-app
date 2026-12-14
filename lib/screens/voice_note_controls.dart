import 'package:flutter/material.dart';
import '../widgets.dart';
import '../strings.dart';

String voiceNoteClock(Duration time) =>
    '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

class VoiceWave extends StatelessWidget {
  const VoiceWave({
    super.key,
    required this.levels,
    required this.progress,
    this.fillOnAccent = false,
  });
  final List<double> levels;
  final double progress;
  final bool fillOnAccent;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 28,
    child: Row(
      // Time runs chronologically from left to right in both languages.
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < levels.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: (i + 0.5) / levels.length <= progress
                      ? (fillOnAccent ? Colors.white : kMint)
                      : (fillOnAccent
                                ? Colors.white
                                : Theme.of(context).hintColor)
                            .withValues(alpha: .48),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: SizedBox(height: 4 + levels[i].clamp(0, 1) * 24),
              ),
            ),
          ),
      ],
    ),
  );
}

class VoiceRecordingStrip extends StatelessWidget {
  const VoiceRecordingStrip({
    super.key,
    required this.elapsed,
    required this.levels,
    required this.onCancel,
  });
  final Duration elapsed;
  final List<double> levels;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Row(
      children: [
        Icon(Icons.fiber_manual_record, color: t.colorScheme.error, size: 14),
        const SizedBox(width: 6),
        Text(
          voiceNoteClock(elapsed),
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 10),
        Expanded(child: VoiceWave(levels: levels, progress: 1)),
        const SizedBox(width: 8),
        TextButton(onPressed: onCancel, child: Text(T('cancel'))),
      ],
    );
  }
}

class VoiceNotePlayer extends StatelessWidget {
  const VoiceNotePlayer({
    super.key,
    required this.duration,
    required this.position,
    required this.levels,
    required this.playing,
    required this.onToggle,
    this.fillOnAccent = false,
  });
  final Duration duration, position;
  final List<double> levels;
  final bool playing;
  final VoidCallback onToggle;
  final bool fillOnAccent;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton.filledTonal(
        tooltip: T(playing ? 'voice_note_pause' : 'voice_note_play'),
        onPressed: onToggle,
        icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VoiceWave(
              levels: levels,
              fillOnAccent: fillOnAccent,
              progress: duration.inMilliseconds == 0
                  ? 0
                  : position.inMilliseconds / duration.inMilliseconds,
            ),
            Text(
              voiceNoteClock(playing ? position : duration),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 11,
                color: fillOnAccent
                    ? Colors.white
                    : Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
