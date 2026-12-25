import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'widgets.dart';

/// حركات UI Moments المستخدمة في التطبيق (نسخ، لايك، كود، جرس).
/// كل القيم من ملف Actions: نفس التوقيتات ونفس منحنيات الحركة،
/// والألوان من ثيم دايرة (الدهبي) مش من الصفحة.

const Cubic kSpring = Cubic(.3, 1.45, .5, 1);
const Cubic kEaseOut = Cubic(.16, 1, .3, 1);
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

/// مسار علامة الصح بتترسم بالتدريج (زي stroke-dashoffset في المرجع).
class _CheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double width;
  _CheckPainter(this.progress, this.color, this.width);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * .22, size.height * .53)
      ..lineTo(size.width * .42, size.height * .74)
      ..lineTo(size.width * .79, size.height * .28);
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
      o.progress != progress || o.color != color;
}

/// زرار النسخ: أيقونة الكليب بتصغر وتختفي، وعلامة الصح بتترسم،
/// والنص بيتقلب من «نسخ» لـ«تم النسخ» وبيرجع بعد ١٦٠٠ مللي.
class CopyMorph extends StatefulWidget {
  final bool done;
  final String label;
  final String doneLabel;
  final double iconSize;
  final TextStyle? style;
  final Color? color;
  const CopyMorph({
    super.key,
    required this.done,
    required this.label,
    required this.doneLabel,
    this.iconSize = 14,
    this.style,
    this.color,
  });
  @override
  State<CopyMorph> createState() => _CopyMorphState();
}

class _CopyMorphState extends State<CopyMorph>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.done) c.value = 1;
  }

  @override
  void didUpdateWidget(CopyMorph old) {
    super.didUpdateWidget(old);
    if (widget.done != old.done) {
      widget.done ? c.forward() : c.reverse();
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = widget.color ?? Theme.of(context).hintColor;
    final style = (widget.style ??
            TextStyle(fontSize: 12, height: 1.2, color: col))
        .copyWith(color: col);
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final k = c.value;
        final spring = kSpring.transform(k.clamp(0.0, 1.0));
        final draw = kEaseOut.transform(((k - .25) / .75).clamp(0.0, 1.0));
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
                    opacity: (1 - k).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1 - .6 * k,
                      child: Icon(Icons.copy_rounded, size: widget.iconSize, color: col),
                    ),
                  ),
                  Opacity(
                    opacity: k.clamp(0.0, 1.0),
                    child: CustomPaint(
                      size: Size.square(widget.iconSize),
                      painter: _CheckPainter(draw, col, widget.iconSize * .12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            ClipRect(
              child: SizedBox(
                height: widget.iconSize + 3,
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Transform.translate(
                      offset: Offset(0, -1.1 * widget.iconSize * spring),
                      child: Opacity(
                        opacity: (1 - k * 1.4).clamp(0.0, 1.0),
                        child: Text(widget.label, style: style),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, (1 - spring) * 1.1 * widget.iconSize),
                      child: Opacity(
                        opacity: (k * 1.4 - .4).clamp(0.0, 1.0),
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

/// قلب المفضلة: بينبض، وحلقة بتكبر وتتلاشى، وشرارات بتتطاير، والرقم بيتقلب.
class LikeBurst extends StatefulWidget {
  final bool liked;
  final VoidCallback onTap;
  final int count;
  final double size;
  final Color? color;
  const LikeBurst({
    super.key,
    required this.liked,
    required this.onTap,
    this.count = 0,
    this.size = 46,
    this.color,
  });
  @override
  State<LikeBurst> createState() => _LikeBurstState();
}

class _LikeBurstState extends State<LikeBurst> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  @override
  void didUpdateWidget(LikeBurst old) {
    super.didUpdateWidget(old);
    if (widget.liked && !old.liked) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = widget.color ?? kMoment;
    final on = widget.liked;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) {
            final t = c.value;
            final beat = t == 0
                ? 1.0
                : kf(Curves.easeOut.transform(t),
                    const [1, .7, 1.28, .95, 1]);
            final ringP = Curves.easeOut.transform((t / .93).clamp(0.0, 1.0));
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (t > 0 && t < 1)
                  CustomPaint(
                    size: Size.square(widget.size * 1.9),
                    painter: _BurstPainter(t, ringP, col, widget.size),
                  ),
                Transform.scale(
                  scale: beat,
                  child: Icon(
                    on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: widget.size * .52,
                    color: on ? col : Theme.of(context).hintColor,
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

class _BurstPainter extends CustomPainter {
  final double t;
  final double ringP;
  final Color color;
  final double base;
  _BurstPainter(this.t, this.ringP, this.color, this.base);

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    // الحلقة: من ٠.٤ لـ١.٥٥ وبتختفي
    final r = base * .5 * (.4 + 1.15 * ringP);
    canvas.drawCircle(
      ctr,
      r,
      Paint()
        ..color = color.withValues(alpha: (.9 * (1 - ringP)).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // ٨ شرارات بتتطاير
    final sp = ((t - .1) / .9).clamp(0.0, 1.0);
    if (sp <= 0 || sp >= 1) return;
    final e = Curves.easeOutCubic.transform(sp);
    for (var i = 0; i < 8; i++) {
      final angle = i / 8 * math.pi * 2 + .2;
      final dist = (i.isEven ? 42.0 : 34.0) * base / 54;
      final pos = ctr + Offset(math.cos(angle) * dist * e, math.sin(angle) * dist * e);
      canvas.drawCircle(
        pos,
        (i.isEven ? 3.0 : 2.0) * (1 - e),
        Paint()
          ..color = (i.isEven ? color : color.withValues(alpha: .75))
              .withValues(alpha: 1 - e),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter o) => o.t != t;
}

/// بوكسات كود التحقق: بتفضل مربعات منفصلة، وبتظهر إطار أحمر متقطع وتهتز لما الكود غلط.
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
    this.length = 4,
    this.onFilled,
  });
  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  final _nodes = <FocusNode>[];
  final _ctrls = <TextEditingController>[];

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.length; i++) {
      _nodes.add(FocusNode());
      _ctrls.add(TextEditingController());
    }
    _syncFromParent();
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
    if (widget.controller.text != _ctrls.map((x) => x.text).join()) _syncFromParent();
  }

  @override
  void dispose() {
    c.dispose();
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
    final border = widget.error
        ? kDanger
        : widget.ok
            ? kMoment
            : t.dividerColor;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final k = Curves.easeOut.transform(c.value.clamp(0.0, 1.0));
        final dx = c.value == 0
            ? 0.0
            : kf(k, const [0, -9, 8, -6, 4, 0]);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 52,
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
                      color: widget.error ? kDanger : null,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: border,
                          width: 1.5,
                          style: widget.error
                              ? BorderStyle.solid
                              : BorderStyle.solid,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: widget.error ? kDanger : kMoment, width: 1.5),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: border, width: 1.5),
                      ),
                    ),
                    onChanged: (v) {
                      if (v.length > 1) {
                        final digits = v.replaceAll(RegExp(r'\D'), '');
                        for (var j = 0; j < digits.length && i + j < widget.length; j++) {
                          _ctrls[i + j].text = digits[j];
                        }
                        final next = math.min(widget.length - 1, i + digits.length);
                        _nodes[next].requestFocus();
                        setState(() {});
                        _push();
                        return;
                      }
                      if (v.isNotEmpty && i < widget.length - 1) {
                        _nodes[i + 1].requestFocus();
                      }
                      _push();
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// جرس الإشعارات: بيتقلب لما يتفتح، والشرطة بتترسم لما يتقفل، والبادج بيصغر.
class BellToggle extends StatefulWidget {
  final bool on;
  final VoidCallback onTap;
  final double size;
  const BellToggle({super.key, required this.on, required this.onTap, this.size = 44});
  @override
  State<BellToggle> createState() => _BellToggleState();
}

class _BellToggleState extends State<BellToggle> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );

  @override
  void didUpdateWidget(BellToggle old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final col = widget.on ? kMoment : t.hintColor;
    return InkWell(
      customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) {
            final k = c.value;
            final deg = k == 0
                ? 0.0
                : kf(Curves.easeOut.transform(k), const [0, 18, -15, 11, -7, 3, 0]);
            return Transform.rotate(
              angle: deg * math.pi / 180,
              child: Icon(
                widget.on ? Icons.notifications_rounded : Icons.notifications_off_rounded,
                size: widget.size * .58,
                color: col,
              ),
            );
          },
        ),
      ),
    );
  }
}
