// مؤشر انتظار مساعد دايرا: أيقونة التطبيق نفسها متحركة.
// الحلقة الكريمية بفتحتها + النقطة الدهبي بيلفّوا مع بعض، والنقطة بتدخل
// لحد مركز الدوايرة الرمادية وترجع، والدوايرة الداخلية ثابتة.
// كل الأرقام دي معتمدة من عبدالرحمن (فيديو mark_indicator5).
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'widgets.dart';

/// مؤشر انتظار بشكل أيقونة دايرا: الحلقة والدوايرة ثابتين،
/// والنقطة الدهبي بتلف حوالين الحلقة ببطء، مع تنفّس ٥٪.
class MarkIndicator extends StatefulWidget {
  const MarkIndicator({
    super.key,
    this.phrases = const ['بيفكّر...', 'بيراجع سؤالك...', 'بيرتّب الأفكار...'],
  });

  final List<String> phrases;

  @override
  State<MarkIndicator> createState() => _MarkIndicatorState();
}

class _MarkIndicatorState extends State<MarkIndicator> with TickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3500),
  )..repeat();
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  Timer? _phrase;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _phrase = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (!mounted) return;
      setState(() => _i = (_i + 1) % widget.phrases.length);
    });
  }

  @override
  void dispose() {
    _phrase?.cancel();
    _orbit.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final base = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final hi = theme.colorScheme.onSurface.withValues(alpha: 0.92);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _orbit,
            builder: (_, __) {
              final t = _orbit.value;
              // تنفّس ٤٪ متزامن مع اللفة نفسها
              final breathe = 1 + 0.04 * math.sin(2 * math.pi * (t + 0.15));
              return Transform.scale(
                scale: breathe,
                child: CustomPaint(
                  size: const Size(22, 22),
                  painter: _MarkPainter(t: t),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          AnimatedBuilder(
            animation: _shimmer,
            builder: (_, child) {
              final pos = isRtl ? 1.5 - (_shimmer.value * 2.0) : -0.5 + (_shimmer.value * 2.0);
              return ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (b) => LinearGradient(
                  begin: Alignment(pos - 0.6, 0),
                  end: Alignment(pos + 0.6, 0),
                  colors: [base, hi, base],
                  stops: const [0.0, 0.5, 1.0],
                ).createShader(b),
                child: child,
              );
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                widget.phrases[_i],
                key: ValueKey(_i),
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

/// نفس نسب أيقونة التطبيق (DairaMark): حلقة كريمي مفتوحة، دوايرة سليت، نقطة دهبي.
/// الحلقة + النقطة بيلفّوا مع بعض كوحدة واحدة، والدوايرة الداخلية ثابتة.
class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.t});
  final double t; // 0..1 من اللفة

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w / 2, w / 2);
    final r = w * 0.42;
    const half = 0.38;

    // الدوايرة الداخلية ثابتة
    canvas.drawCircle(c, w * 0.1667, Paint()..color = kSlate);

    // حركة حيّة: لفة كاملة كل ٣٫٥ ثانية، بس السر بيتغير بشكل طبيعي
    // (مكوّن إضافي بيسبق ويعدّي شوية ويرجع) — مش لفة ميكانيكية ولا وقفة فجائية.
    final turn = t + 0.10 * math.sin(2 * math.pi * t) + 0.03 * math.sin(4 * math.pi * t);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn * 2 * math.pi);
    canvas.translate(-c.dx, -c.dy);

    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 4 + half,
      2 * math.pi - 2 * half,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.10
        ..strokeCap = StrokeCap.round
        ..color = kCream,
    );
    // النقطة بتلف مع الحلقة، وكل لفة بتدخل لجوه ناحية الدوايرة وترجع.
    // s من 0 (على الحلقة) لـ1 (قرب الدوايرة) بشكل ناعم: السر بيبقى صفر في
    // الطرفين فمفيش أي قفزة أو جلتش في لحظة تغيير الاتجاه.
    final s = 0.5 * (1 - math.cos(2 * math.pi * t));
    final rOut = w * 0.42;
    // المدى الكامل: من الحلقة لحد مركز الدوايرة الداخلية وترجع.
    final rDot = rOut * (1 - s);
    canvas.drawCircle(
      c + Offset(math.cos(-math.pi / 4) * rDot, math.sin(-math.pi / 4) * rDot),
      // ٨٠٪ في المركز (إحساس بالعمق) و١٠٠٪ على الحلقة
      w * 0.085 * (1 - 0.20 * s),
      Paint()..color = kPink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.t != t;
}
