import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// نجمة بشبكة عنكبوتية — ٣ نسخ للمعاينة قبل أي بناء في التطبيق.
/// كلها دهبي، مفيش نيون ولا جلو، والحركة easing مش خطية.
class StarVariantIndicator extends StatefulWidget {
  const StarVariantIndicator({
    super.key,
    required this.variant,
    this.phrases = const ['بيفكّر...', 'بيراجع سؤالك...', 'بيرتّب الأفكار...'],
    this.accent = const Color(0xFFE0A63C),
  });

  final int variant; // 1 صلبة، 2 سلكية، 3 شبه شفافة
  final List<String> phrases;
  final Color accent;

  @override
  State<StarVariantIndicator> createState() => _StarVariantIndicatorState();
}

class _StarVariantIndicatorState extends State<StarVariantIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6000),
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
    _spin.dispose();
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
            animation: Listenable.merge([_spin, _shimmer]),
            builder: (_, __) {
              // دوران بإيزنج: السر بيتغير جوه اللفة بس الموضع متصل.
              final t = Curves.easeInOutCubic.transform(_spin.value);
              final breathe = 0.94 + 0.06 * math.sin(_shimmer.value * 2 * math.pi);
              return Transform.rotate(
                angle: t * 2 * math.pi,
                child: Transform.scale(
                  scale: breathe,
                  child: CustomPaint(
                    size: const Size(21, 21),
                    painter: _StarWebPainter(widget.variant, widget.accent),
                  ),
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

class _StarWebPainter extends CustomPainter {
  _StarWebPainter(this.variant, this.accent);
  final int variant;
  final Color accent;

  static const _light = Color(0xFFF6D89A);
  static const _deep = Color(0xFF9A6B22);

  /// سيلويت نجمة خماسية كلاسيكية واضحة — نفس الشكل في النسختين.
  Path _star(Offset c, double outer, double inner) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final x = c.dx + math.cos(a) * r;
      final y = c.dy + math.sin(a) * r;
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    // هامش صغير عشان القمم متتقصش، والنجمة تفضل واضحة في ٢١ بكسل.
    final outer = size.width * 0.46;
    final inner = outer * 0.42;
    final star = _star(c, outer, inner);
    final rect = Rect.fromCircle(center: c, radius: outer);

    if (variant == 2) {
      // سلكية: السيلويت نفسه بخط واضح، وجواه خطوط رفيعة.
      canvas.save();
      canvas.translate(outer * 0.05, outer * 0.05);
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round
          ..color = _deep.withValues(alpha: .35),
      );
      canvas.restore();
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9
          ..strokeJoin = StrokeJoin.round
          ..color = accent,
      );
      _web(canvas, c, outer, inner, clip: star, color: accent, alpha: .5, width: .55);
      return;
    }

    // ١) مجسّمة: تعبئة متدرّجة + حافة سفلية أغمق بسيطة = عمق من غير أي جلو.
    canvas.save();
    canvas.translate(0, outer * 0.05);
    canvas.drawPath(star, Paint()..color = _deep.withValues(alpha: .55));
    canvas.restore();
    canvas.drawPath(
      star,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ _light, accent, _deep ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeJoin = StrokeJoin.round
        ..color = _deep.withValues(alpha: .45),
    );
    // الشبكة: خطوط رفيعة على السطح، مقصوصة جوه النجمة فمش بتلمس السيلويت.
    _web(canvas, c, outer, inner, clip: star, color: _deep, alpha: .40, width: .5);
  }

  /// شبكة عنكبوتية: ٥ خطوط من المركز للقمم + حلقتين داخليتين.
  /// كلها جوه حدود النجمة (٧٥٪ من القمة) عشان السيلويت يفضل نضيف.
  void _web(Canvas canvas, Offset c, double outer, double inner,
      {required Path clip, required Color color, required double alpha, required double width}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: alpha);

    canvas.save();
    canvas.clipPath(clip);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.drawLine(
        c,
        Offset(c.dx + math.cos(a) * outer * 0.74, c.dy + math.sin(a) * outer * 0.74),
        paint,
      );
    }
    for (final f in const [0.40, 0.66]) {
      canvas.drawPath(_star(c, outer * f, inner * f), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StarWebPainter old) =>
      old.variant != variant || old.accent != accent;
}
