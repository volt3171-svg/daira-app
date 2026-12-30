import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'widgets.dart';

/// حركات UI Moments المستخدمة في التطبيق (نسخ، لايك، كود، جرس).
/// كل القيم من ملف Actions: نفس التوقيتات ونفس منحنيات الحركة،
/// والألوان من ثيم دايرة (الدهبي) مش من الصفحة.

const Cubic kSpring = Cubic(.3, 1.45, .5, 1);
const Cubic kEaseOut = Cubic(.16, 1, .3, 1);
/// منحنى `ease` بتاع CSS (cubic-bezier(.25,.1,.25,1)).
const Cubic kCssEase = Cubic(.25, .1, .25, 1);
const Color kMoment = kSealGold;

double kf(double p, List<double> vals, [List<double>? offs]) {
  final o = offs ?? List<double>.generate(vals.length, (i) => i / (vals.length - 1));
  if (p <= o.first) return vals.first;
  if (p >= o.last) return vals.last;
  for (var i = 0; i < o.length - 1; i++) {
    if (p >= o[i] && p <= o[i + 1]) {
      final f = (p - o[i]) / (o[i + 1] - o[i]);
      return vals[i] + (vals[i + 1] - vals[i]) * f;
    }
  }
  return vals.last;
}

/// زرار النسخ — قيم مرجع UI Moments حرفيًا:
/// الكليب scale ٠.٤ وopacity ٠ في ٠.٣٥/٠.٢ ثانية (سبرينج)، وعلامة الصح
/// stroke ٢.٢ على مربع ٢٠، dasharray ١٦، بتترسم dashoffset ١٦→٠ في ٠.٣٥
/// ثانية ease بعد ٠.١ ثانية، والنص بيتقلب ١١٠٪ في ٠.٤ ثانية سبرينج + opacity
/// ٠.٢٥ ثانية. ولون الزرار بيبقى --ok لما يخلص.
class CopyMorph extends StatefulWidget {
  final bool done;
  final String label;
  final String doneLabel;
  final double iconSize;
  final TextStyle? style;
  final Color? color;
  final Color? doneColor;
  const CopyMorph({
    super.key,
    required this.done,
    required this.label,
    required this.doneLabel,
    this.iconSize = 18,
    this.style,
    this.color,
    this.doneColor,
  });
  @override
  State<CopyMorph> createState() => _CopyMorphState();
}

class _CopyMorphState extends State<CopyMorph>
    with SingleTickerProviderStateMixin {
  // ٤٥٠ = ١٠٠ تأخير + ٣٥٠ رسم علامة الصح (زي .35s ease .1s في المرجع).
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: widget.done ? 1 : 0,
  );

  @override
  void didUpdateWidget(CopyMorph old) {
    super.didUpdateWidget(old);
    if (widget.done != old.done) widget.done ? c.forward() : c.reverse();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? Theme.of(context).hintColor;
    final done = widget.doneColor ?? base;
    final style =
        (widget.style ?? TextStyle(fontSize: 14, height: 1.2, color: base))
            .copyWith(color: Color.lerp(base, done, c.value.clamp(0, 1)));
    final lineH = (style.fontSize ?? 14) * 1.25;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final ms = c.value * 450;
        // أيقونة الكليب: scale .35s spring + opacity .2s
        final clip = kSpring.transform((ms / 350).clamp(0.0, 1.0));
        final clipOp = 1 - (ms / 200).clamp(0.0, 1.0);
        // علامة الصح: .35s ease بعد .1s
        final draw = kEaseOut.transform(((ms - 100) / 350).clamp(0.0, 1.0));
        // النص: translate ١١٠٪ في .4s spring + opacity .25s
        final swap = kSpring.transform((ms / 400).clamp(0.0, 1.0));
        final swapOp = (ms / 250).clamp(0.0, 1.0);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: widget.iconSize,
              height: widget.iconSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: clipOp.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1 - .6 * clip,
                      child: Icon(Icons.copy_rounded,
                          size: widget.iconSize, color: style.color),
                    ),
                  ),
                  Opacity(
                    opacity: (ms / 200).clamp(0.0, 1.0),
                    child: CustomPaint(
                      size: Size.square(widget.iconSize),
                      painter: _CheckPainter(
                          draw, style.color ?? base, widget.iconSize * 2.2 / 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 9),
            ClipRect(
              child: SizedBox(
                height: lineH,
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Transform.translate(
                      offset: Offset(0, -1.1 * lineH * swap),
                      child: Opacity(
                        opacity: (1 - swapOp).clamp(0.0, 1.0),
                        child: Text(widget.label, style: style),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, (1 - swap) * 1.1 * lineH),
                      child: Opacity(
                        opacity: swapOp.clamp(0.0, 1.0),
                        child: Text(widget.doneLabel, style: style),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// مسار علامة الصح زي المرجع بالظبط (مربع ٢٠): M4.5 10.5 l3.5 3.5 l7.5 -8
class _CheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double width;
  _CheckPainter(this.progress, this.color, this.width);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 20;
    final p = Path()
      ..moveTo(4.5 * k, 10.5 * k)
      ..lineTo(8 * k, 14 * k)
      ..lineTo(15.5 * k, 6 * k);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (progress <= 0) return;
    if (progress >= 1) {
      canvas.drawPath(p, paint);
      return;
    }
    for (final m in p.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter o) =>
      o.progress != progress || o.color != color || o.width != width;
}

/// قلب المفضلة — قيم المرجع: زرار ٥٤ بحد ١ وظل وخلفية مرفوعة، القلب ٢٤
/// stroke ١.٨ وبيمتلي لما يتلايك، نبضة ٥٢٠ مللي [١، .٧، ١.٢٨، .٩٥، ١]
/// (والفك ٢٤٠ مللي [١، .٨٢، ١])، حلقة بحد ٢ من inset -٢ بتكبر .٤→١.٥٥
/// في ٥٢٠ مللي، و٨ شرارات ٦/٤ بكسل بتطير ٥٦٠ مللي بعد ٦٠ مللي.
class LikeBurst extends StatefulWidget {
  final bool liked;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final Color? sparkColor;

  /// من غير دايرة وخلفية: القلب والحلقة والشرارات بس، للاستخدام جوه الفيد.
  final bool bare;
  const LikeBurst({
    super.key,
    required this.liked,
    required this.onTap,
    this.size = 54,
    this.color,
    this.sparkColor,
    this.bare = false,
  });
  @override
  State<LikeBurst> createState() => _LikeBurstState();
}

class _LikeBurstState extends State<LikeBurst>
    with SingleTickerProviderStateMixin {
  static const _cRing = Cubic(.2, .7, .3, 1);
  static const _cSpark = Cubic(.15, .75, .3, 1);

  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didUpdateWidget(LikeBurst old) {
    super.didUpdateWidget(old);
    if (widget.liked != old.liked) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final love = widget.color ?? kMoment;
    final spark = widget.sparkColor ?? t.colorScheme.onSurface;
    final on = widget.liked;
    final dark = t.brightness == Brightness.dark;
    final raised = t.cardTheme.color ??
        (dark ? const Color(0xFF232326) : Colors.white);
    final shadows = dark
        ? const [
            BoxShadow(color: Color(0x80000000), blurRadius: 2, offset: Offset(0, 1)),
            BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 8)),
          ]
        : const [
            BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1)),
            BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 6)),
          ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) {
            final ms = c.value * 620;
            final running = c.isAnimating;
            final beatMs = on ? 520.0 : 240.0;
            final beatP = Curves.easeOut.transform((ms / beatMs).clamp(0.0, 1.0));
            final beat = !running
                ? 1.0
                : on
                    ? kf(beatP, const [1, .7, 1.28, .95, 1])
                    : kf(beatP, const [1, .82, 1]);
            final ringP = _cRing.transform((ms / 520).clamp(0.0, 1.0));
            final sparkP = _cSpark.transform(((ms - 60) / 560).clamp(0.0, 1.0));
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (!widget.bare)
                  Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      color: raised,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.dividerColor),
                      boxShadow: shadows,
                    ),
                  ),
                if (on && running)
                  CustomPaint(
                    size: Size.square(widget.size * 2.4),
                    painter: _BurstPainter(
                      ringP: ringP,
                      sparkP: sparkP,
                      showSparks: ms > 60,
                      color: love,
                      sparkColor: spark,
                      base: widget.size,
                    ),
                  ),
                Transform.scale(
                  scale: beat,
                  child: SizedBox(
                    width: widget.size * 24 / 54,
                    height: widget.size * 24 / 54,
                    child: CustomPaint(
                      painter: _HeartPainter(
                        color: on ? love : t.hintColor,
                        filled: on,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// قلب المرجع نفسه: مسار ٢٤، stroke ١.٨، وبيتملي لما يتلايك.
class _HeartPainter extends CustomPainter {
  final Color color;
  final bool filled;
  _HeartPainter({required this.color, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    canvas.scale(k);
    final p = Path()
      ..moveTo(12, 20.5)
      ..cubicTo(12, 20.5, 4.5, 15.9, 4.5, 10.3)
      ..arcToPoint(const Offset(12, 7.4),
          radius: const Radius.circular(4.3), clockwise: true)
      ..arcToPoint(const Offset(19.5, 10.3),
          radius: const Radius.circular(4.3), clockwise: true)
      ..cubicTo(19.5, 15.9, 12, 20.5, 12, 20.5)
      ..close();
    if (filled) {
      canvas.drawPath(p, Paint()..color = color);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HeartPainter o) =>
      o.color != color || o.filled != filled;
}

/// الحلقة والشرارات: الحلقة بحد ٢ على inset -٢، والشرارات ٨ (٦ بكسل للفردي
/// و٤ للزوجي) بتطير لمسافة ٤٢/٣٤ بكسل وتصغر لـ٠.٢ وتختفي.
class _BurstPainter extends CustomPainter {
  final double ringP;
  final double sparkP;
  final bool showSparks;
  final Color color;
  final Color sparkColor;
  final double base;
  _BurstPainter({
    required this.ringP,
    required this.sparkP,
    required this.showSparks,
    required this.color,
    required this.sparkColor,
    required this.base,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    // الحلقة: scale .4 → 1.55 وopacity .9 → 0، وحدها ٢ على قطر الزرار + ٤.
    final ringScale = .4 + 1.15 * ringP;
    if (ringP < 1) {
      canvas.drawCircle(
        ctr,
        (base / 2 + 2) * ringScale,
        Paint()
          ..color = color.withValues(alpha: (.9 * (1 - ringP)).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (!showSparks) return;
    for (var i = 0; i < 8; i++) {
      final angle = i / 8 * math.pi * 2 + .2;
      final dist = (i.isEven ? 42.0 : 34.0) * base / 54;
      final r0 = (i.isEven ? 3.0 : 2.0) * base / 54;
      final pos = ctr +
          Offset(math.cos(angle) * dist * sparkP, math.sin(angle) * dist * sparkP);
      final op = (1 - sparkP).clamp(0.0, 1.0);
      canvas.drawCircle(
        pos,
        r0 * (1 - .8 * sparkP),
        Paint()
          ..color = (i.isOdd ? sparkColor : color).withValues(alpha: op),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter o) =>
      o.ringP != ringP || o.sparkP != sparkP;
}

/// بوكسات كود التحقق — المرجع: ٤٢×٥٠، حد ١.٥، radius ١٢، خط ٢٢/٦٥٠،
/// والإطار بيبقى متقطع بلون التحذير لما الكود غلط، وبيتنطط ١→١.١٢→١ لما يبقى صح.
class CodeBoxes extends StatefulWidget {
  final TextEditingController controller;
  final bool error;
  final bool ok;
  final int length;
  final VoidCallback? onFilled;
  const CodeBoxes({
    super.key,
    required this.controller,
    this.error = false,
    this.ok = false,
    this.length = 6,
    this.onFilled,
  });
  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes>
    with TickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  final _nodes = <FocusNode>[];
  final _ctrls = <TextEditingController>[];

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.length; i++) {
      final node = FocusNode();
      node.addListener(() {
        if (mounted) setState(() {});
      });
      _nodes.add(node);
      _ctrls.add(TextEditingController());
    }
    _syncFromParent();
    // التركيز يبدأ على أول خانة على طول
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _nodes.isNotEmpty) _nodes.first.requestFocus();
    });
  }

  void _syncFromParent() {
    final v = widget.controller.text;
    for (var i = 0; i < widget.length; i++) {
      _ctrls[i].text = i < v.length ? v[i] : '';
    }
  }

  void _push() {
    widget.controller.text = _ctrls.map((x) => x.text).join();
    if (widget.controller.text.length == widget.length) widget.onFilled?.call();
  }

  @override
  void didUpdateWidget(CodeBoxes old) {
    super.didUpdateWidget(old);
    if (widget.error && !old.error) c.forward(from: 0);
    if (old.error && !widget.error) c.value = 0;
    if (widget.ok && !old.ok) _pop.forward(from: 0);
    if (widget.controller.text != _ctrls.map((x) => x.text).join()) {
      _syncFromParent();
    }
  }

  @override
  void dispose() {
    c.dispose();
    _pop.dispose();
    for (final n in _nodes) {
      n.dispose();
    }
    for (final x in _ctrls) {
      x.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final raised = t.cardTheme.color ??
        (dark ? const Color(0xFF232326) : Colors.white);
    final line = t.dividerColor;
    final accent = kMoment;
    final soft = accent.withValues(alpha: .09);
    return AnimatedBuilder(
      animation: Listenable.merge([c, _pop]),
      builder: (_, __) {
        final k = Curves.easeOut.transform(c.value.clamp(0.0, 1.0));
        final dx = c.value == 0 ? 0.0 : kf(k, const [0, -9, 8, -6, 4, 0]);
        return Transform.translate(
          offset: Offset(dx, 0),
          // الخانات بتتقسم على العرض المتاح، فالستة بيدخلوا على أي مقاس شاشة
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _box(i, t, raised, line, accent, soft)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _box(int i, ThemeData t, Color raised, Color line, Color accent,
      Color soft) {
    final focused = _nodes[i].hasFocus;
    final borderColor = widget.error
        ? kDanger
        : widget.ok
            ? accent
            : focused
                ? accent
                : line;
    final fill = widget.ok
        ? Color.alphaBlend(accent.withValues(alpha: .14), raised)
        : raised;
    // النطة: ١→١.١٢→١ في ٣٢٠ مللي، وكل بوكس متأخر ٦٠ مللي عن اللي قبله.
    final popMs = _pop.value * 500 - i * 60;
    final popScale = popMs <= 0
        ? 1.0
        : kf(Curves.easeOut.transform((popMs / 320).clamp(0.0, 1.0)),
            const [1, 1.12, 1]);
    return Transform.scale(
      scale: popScale,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
          boxShadow: focused && !widget.error
              ? [BoxShadow(color: soft, spreadRadius: 4, blurRadius: 0)]
              : null,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: widget.error
              ? null
              : Border.all(color: borderColor, width: 1.5),
        ),
        child: CustomPaint(
          foregroundPainter: widget.error
              ? _DashBorderPainter(color: borderColor, radius: 12, width: 1.5)
              : null,
          child: TextField(
            controller: _ctrls[i],
            focusNode: _nodes[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(
              fontFamily: kArFont,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: widget.error
                  ? kDanger
                  : widget.ok
                      ? accent
                      : null,
            ),
            cursorColor: accent,
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
            ),
            onChanged: (v) {
              final digits = v.replaceAll(RegExp(r'\D'), '');
              setState(() {
                if (digits.length > 1) {
                  // لصق: لو الكود كامل بيتوزع من أول خانة، ولو جزء بيتوزع من الخانة الحالية
                  final start = digits.length >= widget.length ? 0 : i;
                  for (var j = 0; j < widget.length; j++) {
                    _ctrls[j].text = '';
                  }
                  for (var j = 0;
                      j < digits.length && start + j < widget.length;
                      j++) {
                    _ctrls[start + j].text = digits[j];
                  }
                  final next = math.min(widget.length - 1, start + digits.length);
                  _nodes[next].requestFocus();
                } else if (digits.isEmpty) {
                  // مسح: التركيز يرجع للخانة اللي قبلها
                  if (i > 0) _nodes[i - 1].requestFocus();
                } else if (i < widget.length - 1) {
                  _nodes[i + 1].requestFocus();
                }
              });
              _push();
            },
          ),
        ),
      ),
    );
  }
}

/// إطار متقطع زي border-style: dashed في المرجع.
class _DashBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double width;
  _DashBorderPainter({
    required this.color,
    required this.radius,
    required this.width,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(
            width / 2, width / 2, size.width - width, size.height - width),
        Radius.circular(radius),
      ));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    const dash = 4.0, gap = 3.0;
    for (final m in rrect.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(
          m.extractPath(d, math.min(d + dash, m.length)),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashBorderPainter o) =>
      o.color != color || o.radius != radius || o.width != width;
}

/// جرس الإشعارات — نفس مرجع UI Moments بالظبط:
/// زرار ٥٨×٥٨، حد ١، radius ١٨، خلفية مرفوعة وظل. أيقونة ٢٦×٢٦ بخط ١.٧
/// وأطراف مدورة. اللون muted→accent في ٠.٣ ثانية. الضغط scale .٩٣ في
/// ٠.٣ ثانية سبرينج. الشرطة dasharray ٢٦ / dashoffset ٢٦→٠ في ٠.٣٥ ثانية
/// ease لما تقفل. البادج ٢٠×٢٠ بحد ٢ من لون السطح وخلفية ink، وscale ٠ وهي مقفولة.
class BellToggle extends StatefulWidget {
  final bool on;
  final VoidCallback onTap;
  final int? badge;
  const BellToggle({
    super.key,
    required this.on,
    required this.onTap,
    this.badge,
  });
  @override
  State<BellToggle> createState() => _BellToggleState();
}

class _BellToggleState extends State<BellToggle> with TickerProviderStateMixin {
  static const _box = 58.0;
  static const _icon = 26.0;

  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  late final AnimationController _color = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: widget.on ? 1 : 0,
  );
  late final AnimationController _slash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: widget.on ? 0 : 1,
  );
  bool _down = false;

  @override
  void didUpdateWidget(BellToggle old) {
    super.didUpdateWidget(old);
    if (widget.on == old.on) return;
    _color.animateTo(widget.on ? 1 : 0, curve: kCssEase);
    _slash.animateTo(widget.on ? 0 : 1, curve: kEaseOut);
    if (widget.on) _swing.forward(from: 0);
  }

  @override
  void dispose() {
    _swing.dispose();
    _color.dispose();
    _slash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final raised = t.cardTheme.color ??
        (dark ? const Color(0xFF232326) : Colors.white);
    final ink = t.colorScheme.onSurface;
    final page = t.colorScheme.surface;
    final shadows = dark
        ? const [
            BoxShadow(color: Color(0x80000000), blurRadius: 2, offset: Offset(0, 1)),
            BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 8)),
          ]
        : const [
            BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1)),
            BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 6)),
          ];
    return Semantics(
      button: true,
      toggled: widget.on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? .93 : 1,
          duration: const Duration(milliseconds: 300),
          curve: kSpring,
          child: SizedBox(
            width: _box,
            height: _box,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: _box,
                  height: _box,
                  decoration: BoxDecoration(
                    color: raised,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: t.dividerColor),
                    boxShadow: shadows,
                  ),
                ),
                Center(
                  child: AnimatedBuilder(
                    animation:
                        Listenable.merge([_color, _swing, _slash]),
                    builder: (_, __) {
                      final col = Color.lerp(
                          t.hintColor, kMoment, _color.value.clamp(0.0, 1.0))!;
                      return SizedBox(
                        width: _icon,
                        height: _icon,
                        child: CustomPaint(
                          painter: _BellPainter(
                            color: col,
                            swing: kf(
                              Curves.easeOut.transform(
                                  _swing.value.clamp(0.0, 1.0)),
                              const [0, 18, -15, 11, -7, 3, 0],
                            ),
                            slash: _slash.value.clamp(0.0, 1.0),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (widget.badge != null && widget.badge! > 0)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: AnimatedScale(
                      scale: widget.on ? 1 : 0,
                      duration: const Duration(milliseconds: 350),
                      curve: kSpring,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ink,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: page, width: 2),
                        ),
                        child: Text(
                          '${widget.badge}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                            color: page,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// جرس المرجع: مسار ٢٤، خط ١.٧، أطراف مدورة، والشرطة بتترسم بالتدريج.
class _BellPainter extends CustomPainter {
  final Color color;
  final double swing; // بالدرجات
  final double slash; // ٠ = مخفية، ١ = مرسومة
  _BellPainter({required this.color, required this.swing, required this.slash});

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    canvas.scale(k);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const origin = Offset(12, 3);

    final body = Path()
      ..moveTo(6, 16.5)
      ..lineTo(6, 11)
      ..arcToPoint(const Offset(18, 11),
          radius: const Radius.circular(6), clockwise: true)
      ..lineTo(18, 16.5)
      ..lineTo(19.5, 18.5)
      ..lineTo(4.5, 18.5)
      ..close()
      ..moveTo(12, 3)
      ..lineTo(12, 5);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(swing * math.pi / 180);
    canvas.translate(-origin.dx, -origin.dy);
    canvas.drawPath(body, paint);
    canvas.restore();

    final clapper = Path()
      ..moveTo(10, 20.5)
      ..arcToPoint(const Offset(14, 20.5),
          radius: const Radius.circular(2), clockwise: false);
    canvas.save();
    canvas.translate(origin.dx + swing * .08, origin.dy);
    canvas.rotate(-swing * 1.4 * math.pi / 180);
    canvas.translate(-origin.dx, -origin.dy);
    canvas.drawPath(clapper, paint);
    canvas.restore();

    if (slash > .001) {
      final p = Path()
        ..moveTo(4, 4)
        ..lineTo(20, 20);
      final m = p.computeMetrics().first;
      final len = math.min(26.0 * slash, m.length);
      if (len > 0) canvas.drawPath(m.extractPath(0, len), paint);
    }
  }

  @override
  bool shouldRepaint(_BellPainter o) =>
      o.color != color || o.swing != swing || o.slash != slash;
}
