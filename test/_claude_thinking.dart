import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class ClaudeThinkingIndicator extends StatefulWidget {
  const ClaudeThinkingIndicator({
    super.key,
    this.phrases = const [
      'بيفكّر...',
      'بيراجع سؤالك...',
      'بيرتّب الأفكار...',
    ],
    this.accentColor,
    this.showSeconds = false,
  });

  final List<String> phrases;
  final Color? accentColor;
  final bool showSeconds;

  @override
  State<ClaudeThinkingIndicator> createState() =>
      _ClaudeThinkingIndicatorState();
}

class _ClaudeThinkingIndicatorState extends State<ClaudeThinkingIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _spinCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6000),
  )..repeat();

  late final AnimationController _shimmerCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  Timer? _phraseTimer;
  Timer? _secTimer;
  int _index = 0;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    if (widget.phrases.length > 1) {
      _phraseTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
        if (!mounted) return;
        setState(() => _index = (_index + 1) % widget.phrases.length);
      });
    }
    if (widget.showSeconds) {
      _secTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds++);
      });
    }
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _secTimer?.cancel();
    _spinCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final accent = widget.accentColor ?? const Color(0xFFD97757); // لون كلود الدافئ
    final baseText = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final highlightText = theme.colorScheme.onSurface.withValues(alpha: 0.92);

    final label = widget.showSeconds && _seconds > 0
        ? '${widget.phrases[_index]} ($_secondsث)'
        : widget.phrases[_index];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // نجمة كلود: بتلف ببطء وبتتنفس بهدوء
          AnimatedBuilder(
            animation: Listenable.merge([_spinCtrl, _shimmerCtrl]),
            builder: (_, __) {
              final breathe = 0.88 + 0.14 * math.sin(_shimmerCtrl.value * 2 * math.pi);
              final opacity = 0.72 + 0.28 * math.sin(_shimmerCtrl.value * 2 * math.pi);
              return Transform.rotate(
                angle: _spinCtrl.value * 2 * math.pi,
                child: Transform.scale(
                  scale: breathe,
                  child: CustomPaint(
                    size: const Size(18, 18),
                    painter: _SparkPainter(accent.withValues(alpha: opacity)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          // نص بلمعة Shimmer هادية تمشي مع اتجاه اللغة (RTL/LTR)
          AnimatedBuilder(
            animation: _shimmerCtrl,
            builder: (_, child) {
              final pos = isRtl
                  ? 1.5 - (_shimmerCtrl.value * 2.0)
                  : -0.5 + (_shimmerCtrl.value * 2.0);
              return ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment(pos - 0.6, 0),
                  end: Alignment(pos + 0.6, 0),
                  colors: [baseText, highlightText, baseText],
                  stops: const [0.0, 0.5, 1.0],
                ).createShader(bounds),
                child: child,
              );
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                label,
                key: ValueKey('${_index}_$_seconds'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// يرسم أيقونة الأشعة الناعمة (8 فروع) شبه أيقونة التفكير في كلود
class _SparkPainter extends CustomPainter {
  _SparkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const rays = 8;
    for (int i = 0; i < rays; i++) {
      final angle = (i * 2 * math.pi) / rays;
      final long = i.isEven;
      final inner = r * 0.22;
      final outer = r * (long ? 0.96 : 0.68);
      paint.strokeWidth = long ? 1.9 : 1.4;
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * inner, center.dy + math.sin(angle) * inner),
        Offset(center.dx + math.cos(angle) * outer, center.dy + math.sin(angle) * outer),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.color != color;
}
