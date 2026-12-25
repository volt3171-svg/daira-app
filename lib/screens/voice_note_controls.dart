import 'package:flutter/material.dart';
import '../widgets.dart';
import '../strings.dart';

/// ٠:١٤ — أرقام عربية في الواجهة العربي، لاتينية في الإنجليزي.
String voiceNoteClock(Duration time) {
  final m = time.inMinutes;
  final s = (time.inSeconds % 60).toString().padLeft(2, '0');
  return '${arNum(m)}:${arNum(s)}';
}

/// موجة الصوت: أعمدة حقيقية متفاوتة (من مستويات التسجيل)، الجزء اللي اتسمع دهبي.
class VoiceWave extends StatelessWidget {
  const VoiceWave({
    super.key,
    required this.levels,
    required this.progress,
    this.fillOnAccent = false,
    this.height = 18,
  });
  final List<double> levels;
  final double progress;
  final bool fillOnAccent;
  final double height;

  @override
  Widget build(BuildContext context) {
    final played = fillOnAccent ? Colors.white : accentOn(context);
    final rest = (fillOnAccent ? Colors.white : accentOn(context)).withValues(
      alpha: .26,
    );
    // لو الرسالة القديمة ملهاش مستويات محفوظة، بنرسم موجة هادية بدل ما تبقى خط.
    final lv = levels.isEmpty ? List<double>.generate(18, (i) => .25) : levels;
    return SizedBox(
      height: height,
      child: Row(
        // الوقت بيمشي من الشمال لليمين في اللغتين.
        textDirection: TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < lv.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: (i + 0.5) / lv.length <= progress ? played : rest,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: SizedBox(
                    height: 3 + lv[i].clamp(0.0, 1.0) * (height - 3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// رسالة صوت في الشات: زرار صغير، موجة، ومدة — في سطر واحد نحيف.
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
  Widget build(BuildContext context) {
    final fg = fillOnAccent ? Colors.white : inkOn(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onToggle,
          child: Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fillOnAccent
                  ? Colors.white
                  : (Theme.of(context).brightness == Brightness.dark
                        ? kCream
                        : kOnWhite),
            ),
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 20,
              color: fillOnAccent ? kOnWhite : const Color(0xFF141926),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: VoiceWave(
            levels: levels,
            fillOnAccent: fillOnAccent,
            progress: duration.inMilliseconds == 0
                ? 0
                : position.inMilliseconds / duration.inMilliseconds,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          voiceNoteClock(playing ? position : duration),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: fillOnAccent ? Colors.white70 : fg.withValues(alpha: .75),
          ),
        ),
      ],
    );
  }
}

/// شريط التسجيل: إلغاء، نقطة حمرا وعداد، موجة بتتحرك، وزرار ستوب.
class VoiceRecordingStrip extends StatelessWidget {
  const VoiceRecordingStrip({
    super.key,
    required this.elapsed,
    required this.levels,
    required this.onCancel,
    this.onStop,
  });
  final Duration elapsed;
  final List<double> levels;
  final VoidCallback onCancel;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7);
    return Row(
      children: [
        GestureDetector(
          onTap: onCancel,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.error.withValues(alpha: .14),
            ),
            child: Icon(
              Icons.close_rounded,
              size: 18,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accentOn(context).withValues(alpha: .35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.fiber_manual_record,
                  color: Theme.of(context).colorScheme.error,
                  size: 11,
                ),
                const SizedBox(width: 6),
                Text(
                  voiceNoteClock(elapsed),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: VoiceWave(levels: levels, progress: 1, height: 16),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onStop,
          child: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: kCream,
            ),
            child: const Icon(
              Icons.stop_rounded,
              size: 20,
              color: Color(0xFF141926),
            ),
          ),
        ),
      ],
    );
  }
}
