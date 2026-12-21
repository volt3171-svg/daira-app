import 'dart:math' as math;
import 'package:flutter/material.dart';

/// مقياس السويتش جوه صفوف القوائم. 1.0 = مقاس المرجع 84x46 بالظبط.
const double kInkSwitchRowScale = 0.72;

/// مفتاح أبيض وأسود بحركة "Ink Switch".
/// المقاسات والحركة من المرجع اللي المستخدم بعته، من غير أي لون أخضر.
/// 84x46 في حالته الطبيعية؛ [scale] بيصغّره من غير ما يغيّر أي نسبة.
class InkSwitch extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final double scale;
  const InkSwitch({super.key, required this.value, this.onChanged, this.scale = 1.0});

  static const double w = 84, h = 46, knob = 36;

  @override
  State<InkSwitch> createState() => _InkSwitchState();
}

class _InkSwitchState extends State<InkSwitch> with TickerProviderStateMixin {
  static const _onMs = 640, _offMs = 460, _knobMs = 520, _dotMs = 220, _splashMs = 460, _squashMs = 520;

  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: _onMs), value: widget.value ? 1 : 0);
  late final AnimationController _squash = AnimationController(vsync: this, duration: const Duration(milliseconds: _squashMs));
  bool _turningOn = true;
  bool _hover = false;

  @override
  void didUpdateWidget(InkSwitch old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _turningOn = widget.value;
      final noMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (noMotion) {
        _c.value = widget.value ? 1 : 0;
      } else {
        _c.duration = Duration(milliseconds: _turningOn ? _onMs : _offMs);
        _c.forward(from: 0);
        if (_turningOn) _squash.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _squash.dispose();
    super.dispose();
  }

  void _tap() {
    final cb = widget.onChanged;
    if (cb == null) return;
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) _squash.forward(from: 0);
    cb(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // أبيض وأسود بس: في الوضع الغامق القلب أبيض والمقبض أسود، وفي الفاتح بالعكس.
    final fill = dark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B);
    final knobColor = dark ? const Color(0xFF0B0B0C) : const Color(0xFFFAFAFA);
    final ink = dark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B);
    final s = widget.scale;
    final enabled = widget.onChanged != null;

    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _tap : null,
          child: SizedBox(
            width: InkSwitch.w * s,
            height: math.max(InkSwitch.h * s, 44),
            child: Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _squash]),
                builder: (_, __) => CustomPaint(
                  size: Size(InkSwitch.w * s, InkSwitch.h * s),
                  painter: _InkPainter(
                    p: _c.value,
                    on: widget.value,
                    turningOn: _turningOn,
                    squash: _squash.value,
                    hover: _hover,
                    fill: fill.withValues(alpha: enabled ? 1 : 0.5),
                    knobColor: knobColor.withValues(alpha: enabled ? 1 : 0.5),
                    ink: ink.withValues(alpha: enabled ? 1 : 0.5),
                    scale: s,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  final double p, squash, scale;
  final bool on, turningOn, hover;
  final Color fill, knobColor, ink;

  _InkPainter({
    required this.p,
    required this.on,
    required this.turningOn,
    required this.squash,
    required this.hover,
    required this.fill,
    required this.knobColor,
    required this.ink,
    required this.scale,
  });

  static const _easeFillOn = Cubic(0.2, 0.75, 0.25, 1);
  static const _easeFillOff = Cubic(0.5, 0, 0.3, 1);
  static const _easeKnob = Cubic(0.3, 1.45, 0.5, 1);
  static const _easeSplash = Cubic(0.2, 0.8, 0.3, 1);
  static const _easeSquash = Cubic(0.3, 0.7, 0.4, 1);

  static double _seg(double t, double a, double b, double from, double to) {
    if (t <= a) return from;
    if (t >= b) return to;
    return from + (to - from) * ((t - a) / (b - a));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    const w = InkSwitch.w, h = InkSwitch.h, cy = h / 2;
    final track = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, w, h), const Radius.circular(23));

    // المسار في وضع السكون: حبر بشفافية 11%
    canvas.drawRRect(track, Paint()..color = ink.withValues(alpha: 0.11));

    // التعبئة: دايرا بتكبر من الشمال لما بيتشغّل، وبتصغر ناحية اليمين لما بيتطفي
    double radius = 0, cx = 23;
    if (turningOn) {
      final e = _easeFillOn.transform(p);
      cx = 23;
      radius = e < 0.18 ? 14 * (e / 0.18) : 14 + 66 * ((e - 0.18) / 0.82);
      if (on == false && p == 0) radius = 0;
    } else {
      final e = _easeFillOff.transform(p);
      cx = 61;
      radius = e < 0.7 ? _seg(e, 0, 0.7, 80, 18) : _seg(e, 0.7, 1, 18, 0);
    }
    if (radius > 0.05) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: radius)));
      canvas.drawRRect(track, Paint()..color = fill);
      canvas.restore();
    }

    // مقبض متحرك 38px، وبينضغط مع الدوسة
    final knobT = turningOn
        ? _easeKnob.transform(math.min(1, p / (_InkSwitchState._knobMs / _InkSwitchState._onMs)))
        : 1 - _easeKnob.transform(math.min(1, p / (_InkSwitchState._knobMs / _InkSwitchState._offMs)));
    final dx = 5 + 38 * knobT;
    double sx = 1, sy = 1;
    if (squash > 0 && squash < 1) {
      final q = _easeSquash.transform(squash);
      if (q < 0.32) {
        sx = _seg(q, 0, 0.32, 1, 1.3);
        sy = _seg(q, 0, 0.32, 1, 0.84);
      } else if (q < 0.68) {
        sx = _seg(q, 0.32, 0.68, 1.3, 0.94);
        sy = _seg(q, 0.32, 0.68, 0.84, 1.06);
      } else {
        sx = _seg(q, 0.68, 1, 0.94, 1);
        sy = _seg(q, 0.68, 1, 1.06, 1);
      }
    }
    final kc = Offset(dx + 18, cy);

    // نقط تتناثر من المقبض لحظة التشغيل
    if (turningOn && p > 0) {
      const delays = [40.0, 70.0, 100.0];
      const radii = [22.0, 26.0, 30.0];
      const angles = [-60.0, 0.0, 60.0];
      for (var i = 0; i < 3; i++) {
        final d = delays[i] / _InkSwitchState._onMs;
        final span = _InkSwitchState._splashMs / _InkSwitchState._onMs;
        final local = (p - d) / span;
        if (local <= 0 || local >= 1) continue;
        final e = _easeSplash.transform(local);
        final a = angles[i] * math.pi / 180;
        final pos = Offset(23 + math.cos(a) * radii[i] * e, cy + math.sin(a) * radii[i] * e);
        final r = 2.5 * (1 - e);
        if (r > 0.1) {
          canvas.drawCircle(pos, r, Paint()..color = fill.withValues(alpha: 1 - e));
        }
      }
    }

    // هالة خفيفة وقت الوقوف بالماوس
    if (hover) {
      canvas.drawCircle(kc, 18 + 4, Paint()..color = fill.withValues(alpha: 0.12));
    }

    // المقبض: ظل خفيف + ظل واسع
    canvas.save();
    canvas.translate(kc.dx, kc.dy);
    canvas.scale(sx, sy);
    final knobRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 36, height: 36), const Radius.circular(18));
    canvas.drawRRect(knobRect.shift(const Offset(0, 1)), Paint()..color = const Color(0x1A000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawRRect(knobRect.shift(const Offset(0, 6)), Paint()..color = const Color(0x12000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    canvas.drawRRect(knobRect, Paint()..color = knobColor);

    // النقطة اللي جوه المقبض: بتختفي لما يتشغّل
    final dotScale = turningOn
        ? 1 - (p / (_InkSwitchState._dotMs / _InkSwitchState._onMs)).clamp(0.0, 1.0)
        : (p / (_InkSwitchState._dotMs / _InkSwitchState._offMs)).clamp(0.0, 1.0);
    if (dotScale > 0.01) {
      canvas.save();
      canvas.scale(dotScale);
      final dot = RRect.fromRectAndCorners(
        Rect.fromCenter(center: Offset.zero, width: 12, height: 12),
        topLeft: const Radius.elliptical(6, 6.96),
        topRight: const Radius.elliptical(6, 6.96),
        bottomLeft: const Radius.elliptical(6, 5.04),
        bottomRight: const Radius.elliptical(6, 5.04),
      );
      canvas.drawRRect(dot, Paint()..color = ink);
      canvas.restore();
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InkPainter o) =>
      o.p != p || o.squash != squash || o.hover != hover || o.on != on || o.turningOn != turningOn || o.fill != fill || o.knobColor != knobColor || o.ink != ink || o.scale != scale;
}
