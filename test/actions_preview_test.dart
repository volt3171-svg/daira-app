// معاينة الست تفاعلات من مرجع Actions — كل واحد على الكنترول الحقيقي بتاعه في دايرة.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';
import '_harness.dart';

// ===== palette =====
const Color mint = Color(0xFF2FA98A);
const Color gold = Color(0xFFC9A063);
const Color ink = Color(0xFFEDEEF0);
const Color muted = Color(0xFF98A0A4);
const Color glassFill = Color(0x14FFFFFF);
const Color glassLine = Color(0x24FFFFFF);

// ===== CSS curves =====
final Curve cSpring = Cubic(.3, 1.45, .5, 1);
final Curve cEase = Cubic(.16, 1, .3, 1);
final Curve cEaseOut = Cubic(0, 0, .58, 1);
final Curve cRoll = Cubic(.2, .9, .3, 1.12);
final Curve cPlaneOut = Cubic(.5, 0, .75, 0);
final Curve cPlaneIn = Cubic(.2, .8, .3, 1.15);
final Curve cRing = Cubic(.2, .7, .3, 1);
final Curve cSpark = Cubic(.15, .75, .3, 1);

double prog(int t, int start, int dur) => dur <= 0 ? 1 : ((t - start) / dur).clamp(0.0, 1.0);
double ez(int t, int start, int dur, Curve c) => c.transform(prog(t, start, dur));

/// Web Animations: التوقيت بيتطبق على الإفكت كله، وبعدين الكي فريمز بتتقسم بالتساوي.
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

// ===== type =====
TextStyle tt(double size, {Color c = ink, FontWeight w = FontWeight.w700, double ls = 0}) => TextStyle(
    fontFamily: kAppFont,
    fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Sans'],
    fontSize: size,
    color: c,
    fontWeight: w,
    letterSpacing: ls,
    height: 1.25);
TextStyle hd(double size, {Color c = ink, FontWeight w = FontWeight.w700}) => TextStyle(
    fontFamily: kAppFont, fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Sans'], fontSize: size, color: c, fontWeight: w, height: 1.2);
TextStyle ltn(double size, {Color c = ink, FontWeight w = FontWeight.w600, double ls = .3}) => TextStyle(
    fontFamily: kAppFont, fontFamilyFallback: const ['Noto Sans', 'Noto Sans Arabic'], fontSize: size, color: c, fontWeight: w, letterSpacing: ls);

Widget strip(String label) => Container(
      height: 66,
      alignment: Alignment.center,
      color: const Color(0xFF080C0E),
      child: Text(label, style: hd(16)),
    );

Widget frame(String label, Widget body) => Column(children: [
      strip(label),
      SizedBox(
        width: 360,
        height: 780,
        child: AppBackground(child: body),
      ),
    ]);

// ===== paint helpers =====
class _Glyph extends StatelessWidget {
  final CustomPainter painter;
  final double size;
  const _Glyph(this.painter, this.size);
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: painter));
}

class CopyPainter extends CustomPainter {
  final double clipScale, clipOpacity, checkProgress;
  CopyPainter(this.clipScale, this.clipOpacity, this.checkProgress);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 20;
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale(clipScale);
    canvas.translate(-s.width / 2, -s.height / 2);
    final p = Paint()
      ..color = ink.withOpacity(clipOpacity.clamp(0, 1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final back = Path()
      ..moveTo(13.5 * k, 6.5 * k)
      ..lineTo(13.5 * k, 5 * k)
      ..arcToPoint(Offset(12 * k, 3.5 * k), radius: Radius.circular(1.5 * k))
      ..lineTo(5 * k, 3.5 * k)
      ..arcToPoint(Offset(3.5 * k, 5 * k), radius: Radius.circular(1.5 * k))
      ..lineTo(3.5 * k, 12 * k)
      ..arcToPoint(Offset(5 * k, 13.5 * k), radius: Radius.circular(1.5 * k))
      ..lineTo(6.5 * k, 13.5 * k);
    final front = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(6.5 * k, 6.5 * k, 10 * k, 10 * k), Radius.circular(2.5 * k)));
    canvas.drawPath(back, p);
    canvas.drawPath(front, p);
    canvas.restore();
    if (checkProgress > 0) {
      final cp = Paint()
        ..color = mint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final check = Path()
        ..moveTo(4.5 * k, 10.5 * k)
        ..lineTo(8 * k, 14 * k)
        ..lineTo(15.5 * k, 6 * k);
      final m = check.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * checkProgress.clamp(0, 1)), cp);
    }
  }

  @override
  bool shouldRepaint(CopyPainter o) => o.clipScale != clipScale || o.clipOpacity != clipOpacity || o.checkProgress != checkProgress;
}

class HeartPainter extends CustomPainter {
  final bool filled;
  final Color color;
  HeartPainter(this.filled, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 24;
    final p = Path()
      ..moveTo(12 * k, 20.8 * k)
      ..cubicTo(2.2 * k, 14.2 * k, 3.0 * k, 7.4 * k, 7.7 * k, 6.9 * k)
      ..cubicTo(10.1 * k, 6.6 * k, 11.5 * k, 8.2 * k, 12 * k, 9.3 * k)
      ..cubicTo(12.5 * k, 8.2 * k, 13.9 * k, 6.6 * k, 16.3 * k, 6.9 * k)
      ..cubicTo(21.0 * k, 7.4 * k, 21.8 * k, 14.2 * k, 12 * k, 20.8 * k)
      ..close();
    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 1.8 * k
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(HeartPainter o) => o.filled != filled || o.color != color;
}

class PlanePainter extends CustomPainter {
  final Color color;
  PlanePainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 20;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(17.5 * k, 2.5 * k)
      ..lineTo(9 * k, 11 * k)
      ..moveTo(17.5 * k, 2.5 * k)
      ..lineTo(12.5 * k, 17.5 * k)
      ..lineTo(9 * k, 11 * k)
      ..lineTo(2.5 * k, 7.5 * k)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(PlanePainter o) => o.color != color;
}

class CheckPainter extends CustomPainter {
  final Color color;
  final double progress;
  final double width;
  CheckPainter(this.color, this.progress, this.width);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 20;
    final check = Path()
      ..moveTo(4.5 * k, 10.5 * k)
      ..lineTo(8 * k, 14 * k)
      ..lineTo(15.5 * k, 6 * k);
    final m = check.computeMetrics().first;
    canvas.drawPath(
        m.extractPath(0, m.length * progress.clamp(0, 1)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * k
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(CheckPainter o) => o.progress != progress || o.color != color;
}

class DownPainter extends CustomPainter {
  final Color color;
  DownPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 20;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
        Path()
          ..moveTo(10 * k, 3 * k)
          ..lineTo(10 * k, 13 * k)
          ..moveTo(6 * k, 9 * k)
          ..lineTo(10 * k, 13 * k)
          ..lineTo(14 * k, 9 * k)
          ..moveTo(4 * k, 16.5 * k)
          ..lineTo(16 * k, 16.5 * k),
        p);
  }

  @override
  bool shouldRepaint(DownPainter o) => o.color != color;
}

class BellPainter extends CustomPainter {
  final double slash;
  final double bodyAngle, clapperAngle, clapperDx;
  final Color color;
  BellPainter(this.slash, this.bodyAngle, this.clapperAngle, this.clapperDx, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 24;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final origin = Offset(12 * k, 3 * k);
    void rot(double a, VoidCallback body) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(a);
      canvas.translate(-origin.dx, -origin.dy);
      body();
      canvas.restore();
    }

    rot(bodyAngle, () {
      final bell = Path()
        ..moveTo(6 * k, 16.5 * k)
        ..lineTo(6 * k, 11 * k)
        ..arcToPoint(Offset(18 * k, 11 * k), radius: Radius.circular(6 * k), clockwise: true)
        ..lineTo(18 * k, 16.5 * k)
        ..lineTo(19.5 * k, 18.5 * k)
        ..lineTo(4.5 * k, 18.5 * k)
        ..close()
        ..moveTo(12 * k, 3 * k)
        ..lineTo(12 * k, 5 * k);
      canvas.drawPath(bell, p);
    });
    canvas.save();
    canvas.translate(clapperDx * k, 0);
    rot(clapperAngle, () {
      final clap = Path()
        ..moveTo(10 * k, 20.5 * k)
        ..arcToPoint(Offset(14 * k, 20.5 * k), radius: Radius.circular(2.4 * k), clockwise: false);
      canvas.drawPath(clap, p);
    });
    canvas.restore();
    if (slash > 0) {
      final line = Path()
        ..moveTo(4 * k, 4 * k)
        ..lineTo(20 * k, 20 * k);
      final m = line.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * slash.clamp(0, 1)), p);
    }
  }

  @override
  bool shouldRepaint(BellPainter o) => true;
}

// ===== 1 · نسخ الرابط في دعوة روم =====
Widget copyScene(int t) {
  const tap = 600, hold = 1600;
  final on = t >= tap && t < tap + hold;
  final p = on ? ez(t, tap, 400, cSpring) : 0.0;
  final back = (!on && t >= tap + hold) ? ez(t, tap + hold, 400, cSpring) : 0.0;
  final q = on ? p : (back > 0 ? 1 - back : 0.0);
  final textOut = on ? prog(t, tap, 250) : (back > 0 ? 1 - prog(t, tap + hold, 250) : 0.0);
  final iconOut = on ? ez(t, tap, 350, cSpring) : (back > 0 ? 1 - ez(t, tap + hold, 350, cSpring) : 0.0);
  final check = on ? ez(t, tap + 100, 350, cEase) : 0.0;
  final done = q > .02;
  final labelA = 'انسخ الرابط', labelB = 'اتنسخ';
  final w = 1 - q, h = q;
  return frame('١ · نسخ الرابط — دعوة روم', Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
          color: glassFill,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: glassLine),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: mint.withOpacity(.16), borderRadius: BorderRadius.circular(13)),
              child: const Icon(Icons.groups_rounded, size: 21, color: mint),
            ),
            const SizedBox(width: 12),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('دعوة روم', style: hd(16)),
              Text('المذاكرة الجماعية', style: tt(12, c: muted, w: FontWeight.w500)),
            ]),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0x0AFFFFFF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: glassLine),
            ),
            child: Row(children: [
              Expanded(child: Text('daira.app/r/AB12CD', style: ltn(13.5, c: ink.withOpacity(.86)))),
              Icon(Icons.lock_outline_rounded, size: 15, color: muted.withOpacity(.8)),
            ]),
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: done ? mint.withOpacity(.12) : glassFill,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: done ? mint.withOpacity(.4) : glassLine, width: 1),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: Stack(alignment: Alignment.center, children: [
                    Opacity(opacity: (1 - iconOut).clamp(0, 1), child: _Glyph(CopyPainter(1 - .6 * iconOut, 1, 0), 18)),
                    _Glyph(CopyPainter(.4, 0, check), 18),
                  ]),
                ),
                const SizedBox(width: 9),
                ClipRect(
                  child: Stack(alignment: Alignment.center, children: [
                    Opacity(
                      opacity: (1 - textOut).clamp(0, 1),
                      child: Transform.translate(offset: Offset(0, -20 * q), child: Text(labelA, style: tt(14, c: done ? mint : ink, w: FontWeight.w700))),
                    ),
                    Opacity(
                      opacity: textOut.clamp(0, 1),
                      child: Transform.translate(offset: Offset(0, 20 * (1 - q)), child: Text(labelB, style: tt(14, c: mint, w: FontWeight.w700))),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('اللينك شغال ٧ أيام', style: tt(11.5, c: muted.withOpacity(.75), w: FontWeight.w500))),
        ]),
      ),
    ),
  ));
}

// ===== 2 · لايك على رسالة =====
Widget likeScene(int t) {
  const tap = 400;
  final liked = t >= tap;
  final hp = ez(t, tap, 520, cEaseOut);
  final heartScale = liked ? kf(hp, [1, .7, 1.28, .95, 1]) : 1.0;
  final rp = ez(t, tap, 520, cRing);
  final ringScale = .4 + 1.15 * rp, ringOpacity = liked ? .9 * (1 - rp) : 0.0;
  final rollP = ez(t, tap, 380, cRoll);
  final count = liked ? '129' : '128';
  return frame('٢ · لايك على رسالة', Column(children: [
    const SizedBox(height: 90),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: mint.withOpacity(.18), shape: BoxShape.circle, border: Border.all(color: mint.withOpacity(.35))),
          child: Text('م', style: hd(14, c: mint)),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0x1AFFFFFF),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(6)),
              border: Border.all(color: glassLine),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('محمود', style: tt(12, c: mint, w: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('أنا جاي معاكم بكرة', style: tt(14, w: FontWeight.w500)),
            ]),
          ),
        ),
      ]),
    ),
    const SizedBox(height: 14),
    Padding(
      padding: const EdgeInsets.only(right: 64),
      child: Row(children: [
        SizedBox(
          width: 54,
          height: 54,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: Transform.scale(
                scale: ringScale,
                child: Opacity(
                  opacity: ringOpacity.clamp(0, 1),
                  child: Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: mint, width: 2)),
                  ),
                ),
              ),
            ),
            for (var i = 0; i < 8; i++) _spark(i, t, tap),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                shape: BoxShape.circle,
                border: Border.all(color: liked ? mint.withOpacity(.35) : glassLine),
              ),
              child: Center(
                child: Transform.scale(
                  scale: heartScale,
                  child: _Glyph(HeartPainter(liked, liked ? mint : muted), 24),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 40,
          height: 22,
          child: ClipRect(
            child: Stack(alignment: Alignment.centerLeft, children: [
              Transform.translate(
                offset: Offset(0, -22 * rollP),
                child: Opacity(opacity: (1 - rollP).clamp(0, 1) * .8 + .2, child: Text('128', style: ltn(16, c: ink, w: FontWeight.w700))),
              ),
              Transform.translate(
                offset: Offset(0, 22 * (1 - rollP)),
                child: Opacity(opacity: rollP.clamp(0, 1), child: Text(count, style: ltn(16, c: liked ? mint : ink, w: FontWeight.w700))),
              ),
            ]),
          ),
        ),
      ]),
    ),
  ]));
}

Widget _spark(int i, int t, int tap) {
  final angle = i / 8 * math.pi * 2 + .2;
  final dist = i % 2 == 1 ? 34.0 : 42.0;
  final p = ez(t, tap + 60, 560, cSpark);
  final dx = math.cos(angle) * dist * p, dy = math.sin(angle) * dist * p;
  final size = i % 2 == 1 ? 4.0 : 6.0;
  return Transform.translate(
    offset: Offset(dx, dy),
    child: Transform.scale(
      scale: 1 - .8 * p,
      child: Opacity(
        opacity: t >= tap + 60 ? (1 - p).clamp(0, 1) : 0,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: i % 2 == 1 ? gold : mint, shape: BoxShape.circle),
        ),
      ),
    ),
  );
}

// ===== 3 · زرار الإرسال في الشات =====
Widget sendScene(int t) {
  const tap = 500, reset = 2100;
  final sent = t >= tap && t < reset;
  final back = t >= reset;
  final outP = ez(t, tap, 560, cPlaneOut);
  final inP = ez(t, reset, 480, cPlaneIn);
  final swapP = sent ? ez(t, tap, 400, cSpring) : (back ? 1 - ez(t, reset, 400, cSpring) : 0.0);
  double tx = 0, ty = 0, rot = 0, sc = 1, op = 1;
  if (sent) {
    tx = kf(outP, [0, -4, 70], [0, .2, 1]);
    ty = kf(outP, [0, 3, -46], [0, .2, 1]);
    rot = kf(outP, [0, 8 * math.pi / 180, -14 * math.pi / 180], [0, .2, 1]);
    sc = kf(outP, [1, 1, .5], [0, .2, 1]);
    op = kf(outP, [1, 1, 0], [0, .2, 1]);
  } else if (back) {
    tx = kf(inP, [-60, 0]);
    ty = kf(inP, [18, 0]);
    rot = kf(inP, [10 * math.pi / 180, 0]);
    sc = kf(inP, [.6, 1]);
    op = kf(inP, [0, 1]);
  }
  return frame('٣ · زرار الإرسال — شات', Column(children: [
    const Spacer(),
    // رسالة فوق عشان يبان إنه شات
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
          decoration: BoxDecoration(
            color: mint.withOpacity(.18),
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomRight: Radius.circular(18), bottomLeft: Radius.circular(6)),
            border: Border.all(color: mint.withOpacity(.28)),
          ),
          child: Text('تمام، نتقابل هناك', style: tt(14, w: FontWeight.w500)),
        ),
      ),
    ),
    const SizedBox(height: 18),
    Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 26),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(color: glassFill, borderRadius: BorderRadius.circular(26), border: Border.all(color: glassLine)),
        child: Row(children: [
          const SizedBox(width: 12),
          Expanded(child: Text('هوصل بعد ربع ساعة', style: tt(13.5, c: muted, w: FontWeight.w500))),
          Container(
            height: 44,
            constraints: const BoxConstraints(minWidth: 104),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: sent ? glassFill : mint,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: sent ? glassLine : mint),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Opacity(
                  opacity: op.clamp(0, 1),
                  child: Transform.translate(
                    offset: Offset(tx, ty),
                    child: Transform.rotate(
                      angle: rot,
                      child: Transform.scale(scale: sc, child: _Glyph(PlanePainter(sent ? mint : const Color(0xFF06201B)), 18)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ClipRect(
                child: Stack(alignment: Alignment.center, children: [
                  Opacity(
                    opacity: (1 - swapP).clamp(0, 1),
                    child: Transform.translate(offset: Offset(0, -19 * swapP), child: Text('ابعت', style: tt(14, c: const Color(0xFF06201B))),
                    ),
                  ),
                  Opacity(
                    opacity: swapP.clamp(0, 1),
                    child: Transform.translate(offset: Offset(0, 19 * (1 - swapP)), child: Text('اتبعت', style: tt(14, c: mint))),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    ),
  ]));
}

// ===== 4 · تحميل ملف مشترك =====
double _dlProgress(int t, int tap) {
  if (t < tap) return 0;
  final r = math.Random(11);
  var p = 0.0, time = tap;
  while (time < t && p < 1) {
    p = math.min(1, p + (p > .8 ? .006 : .004 + r.nextDouble() * .016));
    time += 17;
  }
  return p;
}

Widget dlScene(int t) {
  const tap = 500;
  final p = _dlProgress(t, tap);
  final started = t >= tap;
  final done = p >= 1;
  final width = started ? 124 - 78 * ez(t, tap, 450, cSpring) : 124.0;
  final labelOp = started ? (1 - prog(t, tap, 200)) : 1.0;
  final ringOp = started ? (done ? 0.0 : ez(t, tap + 150, 250, Curves.linear)) : 0.0;
  final checkP = done ? ez(t, tap, 350, cEase) : 0.0;
  return frame('٤ · تحميل ملف مشترك', Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(color: glassFill, borderRadius: BorderRadius.circular(22), border: Border.all(color: glassLine)),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: gold.withOpacity(.16), borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.description_outlined, size: 22, color: gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('خطة المذاكرة.pdf', style: tt(13.5)),
              const SizedBox(height: 2),
              Text('٢.٤ ميجا', style: tt(11.5, c: muted, w: FontWeight.w500)),
            ]),
          ),
          const SizedBox(width: 10),
          Container(
            width: width,
            height: 46,
            decoration: BoxDecoration(
              color: done ? mint : glassFill,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: done ? mint : glassLine),
            ),
            child: Stack(alignment: Alignment.center, children: [
              Opacity(
                opacity: labelOp.clamp(0, 1),
                child: OverflowBox(
                  maxWidth: 220,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _Glyph(DownPainter(ink), 18),
                    const SizedBox(width: 8),
                    Text('نزّل', style: tt(14)),
                  ]),
                ),
              ),
              Opacity(
                opacity: ringOp.clamp(0, 1),
                child: Transform.rotate(
                  angle: -math.pi / 2,
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: CustomPaint(painter: _RingPainter(p)),
                  ),
                ),
              ),
              Opacity(opacity: done ? 1 : 0, child: _Glyph(CheckPainter(const Color(0xFF06201B), checkP, 2.4), 20)),
            ]),
          ),
        ]),
      ),
    ),
  ));
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = 13.0 * s.width / 32;
    canvas.drawCircle(
        c, r, Paint()
          ..color = const Color(0x21FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s.width / 32);
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0, 1),
        false,
        Paint()
          ..color = mint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s.width / 32
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.progress != progress;
}

// ===== 5 · كود دعوة غلط =====
Widget codeScene(int t) {
  const start = 480, err = 480, reset = 1130;
  final shake = ez(t, err, 420, cEaseOut);
  final dx = t >= err ? kf(shake, [0, -9, 8, -6, 4, 0]) : 0.0;
  final isErr = t >= err && t < reset;
  final digits = ['1', '3', '5', '7'];
  final shown = List.generate(4, (i) => t >= 120 + i * 90 && t < reset);
  final hint = isErr ? 'الكود غلط، جرّب تاني' : (t < reset ? 'اكتب كود الدعوة' : 'جرّب الكود تاني');
  return frame('٥ · كود الدعوة — غلط', Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('كود الدعوة', style: tt(12, c: muted, w: FontWeight.w500)),
      const SizedBox(height: 12),
      Transform.translate(
        offset: Offset(dx, 0),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: 42,
              height: 50,
              margin: EdgeInsets.only(left: i == 3 ? 0 : 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isErr ? gold : glassLine, width: 1.5),
                boxShadow: (!isErr && t >= reset && i == 0) ? [BoxShadow(color: mint.withOpacity(.20), blurRadius: 0, spreadRadius: 3)] : null,
              ),
              child: Text(shown[i] ? digits[i] : '', style: tt(22, c: isErr ? gold : ink, w: FontWeight.w700)),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Text(hint, style: tt(12, c: isErr ? gold : muted, w: FontWeight.w500)),
    ]),
  ));
}

// ===== 6 · جرس إشعارات الهيدر =====
Widget bellScene(int t) {
  const offTap = 500, onTap = 1400;
  final on = t >= onTap || t < offTap;
  final slashP = t < offTap ? 0.0 : (t < onTap ? ez(t, offTap, 350, cEase) : 1 - ez(t, onTap, 350, cEase));
  final badgeP = t < offTap ? 1.0 : (t < onTap ? 1 - ez(t, offTap, 350, cSpring) : ez(t, onTap, 350, cSpring));
  final swingP = t >= onTap ? ez(t, onTap, 760, cEaseOut) : 0.0;
  final swing = t >= onTap ? kf(swingP, [0, 18, -15, 11, -7, 3, 0]) : 0.0;
  final clapSwing = t >= onTap ? kf(ez(t, onTap + 40, 760, cEaseOut), [0, 18, -15, 11, -7, 3, 0]) : 0.0;
  final pressed = t < offTap || t >= onTap;
  return frame('٦ · جرس الإشعارات — الهوم', Column(children: [
    const SizedBox(height: 54),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: [
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('مساء الخير', style: tt(12, c: muted, w: FontWeight.w500)),
          Text('عبدو', style: hd(19)),
        ]),
        const Spacer(),
        SizedBox(
          width: 58,
          height: 58,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(color: glassFill, borderRadius: BorderRadius.circular(18), border: Border.all(color: glassLine)),
                child: Center(
                  child: _Glyph(
                    BellPainter(slashP, swing * math.pi / 180, -clapSwing * 1.4 * math.pi / 180, clapSwing * .08, pressed ? mint : muted),
                    26,
                  ),
                ),
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: Transform.scale(
                scale: badgeP.clamp(0, 1.2),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  height: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF0B1114), width: 2),
                  ),
                  child: Text('3', style: ltn(11, c: const Color(0xFF0B1114), w: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ),
      ]),
    ),
    const SizedBox(height: 26),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: [
        Text('الإشعارات', style: tt(13, c: muted, w: FontWeight.w500)),
        const SizedBox(width: 8),
        Text(pressed ? 'شغالة' : 'مقفولة', style: tt(13, c: pressed ? mint : muted, w: FontWeight.w700)),
      ]),
    ),
  ]));
}

// ===== shoot =====
Future<void> shoot(WidgetTester tester, String name, int total, Widget Function(int t) build) async {
  final dir = '/tmp/actions_shot/$name';
  Directory(dir).createSync(recursive: true);
  var i = 0;
  for (var t = 0; t <= total; t += 40) {
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: Directionality(textDirection: TextDirection.rtl, child: build(t)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 1));
    final n = i;
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/f${n.toString().padLeft(3, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    i++;
  }
  // ignore: avoid_print
  print('SHOT $name frames=$i');
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    gGlass.value = true;
  });
  testWidgets('copy', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'copy', 2800, copyScene);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('like', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'like', 1600, likeScene);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('send', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'send', 2800, sendScene);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('dl', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'dl', 3000, dlScene);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('code', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'code', 1900, codeScene);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('bell', (tester) async {
    tester.view.physicalSize = const Size(360, 846);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await shoot(tester, 'bell', 2400, bellScene);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
