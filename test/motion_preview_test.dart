// معاينات الحركة: ٣ ستايلات انتقالات على نفس الحركات.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

const _bg = Color(0xFF0B1220);
const _card = Color(0xFF111A2B);
const _ink = Color(0xFFE9EDF3);
const _dim = Color(0xFF94A3B8);
const _blue = Color(0xFF3B82F6);
const _inBub = Color(0xFF1B2436);
const _outBub = Color(0xFF24405F);
const _W = 360.0, _H = 720.0;

TextStyle _t(double s, {FontWeight w = FontWeight.w400, Color c = _ink}) =>
    TextStyle(fontFamily: kAppFont, fontSize: s, fontWeight: w, color: c, height: 1.2);
TextStyle _h(double s, {FontWeight w = FontWeight.w800, Color c = _ink}) =>
    TextStyle(fontFamily: kHeadFont, fontSize: s, fontWeight: w, color: c, height: 1.2);

// ---------- شاشات ----------
Widget _avatar(double s, String ch, {Color? bg}) => Container(
    width: s, height: s, alignment: Alignment.center,
    decoration: BoxDecoration(color: bg ?? const Color(0xFF243349), shape: BoxShape.circle),
    child: Text(ch, style: _h(s * 0.42, c: _ink)));

class _Row extends StatelessWidget {
  final String name, msg, time, ch;
  final String kind;
  const _Row(this.name, this.msg, this.time, this.ch, {this.kind = 'verified'});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          _avatar(46, ch),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Flexible(child: nameWithBadge(name, kind: kind, badge: 14, style: _t(15.5, w: FontWeight.w700)))]),
            const SizedBox(height: 4),
            Text(msg, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12.5, c: _dim)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(time, style: _t(11, c: _dim)),
            const SizedBox(height: 8),
            Container(width: 9, height: 9, decoration: const BoxDecoration(color: Color(0xFFE2445C), shape: BoxShape.circle)),
          ]),
        ]),
      );
}

Widget _listScreen() => Container(color: _bg, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 22, 18, 6), child: Text('الشاتات', style: _h(24))),
      Expanded(child: ListView(padding: EdgeInsets.zero, children: const [
        _Row('أحمد مصطفى', 'إزيك، عامل إيه؟', '٢:٤٠', 'أ'),
        _Row('منة الله', 'هتيجي بكرة؟', '٢:١٢', 'م', kind: ''),
        _Row('يوسف', 'تمام يا صحبي', '١:٥٥', 'ي', kind: ''),
        _Row('سارة', 'ابعتلي اللينك', '١٢:٣٠', 'س', kind: ''),
        _Row('مجموعة المدرسة', 'عمر: أنا جاي', '١١:٠٥', 'م', kind: ''),
        _Row('كريم', 'ماشي', '١٠:٢٠', 'ك', kind: ''),
      ])),
    ]));

Widget _chatScreen() => Container(color: _bg, child: Column(children: [
      Container(
        padding: const EdgeInsets.fromLTRB(8, 20, 12, 10),
        child: Row(children: [
          const Icon(Icons.arrow_back_ios_new, size: 18, color: _ink),
          const SizedBox(width: 8), _avatar(34, 'أ'), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [nameWithBadge('أحمد مصطفى', kind: 'verified', badge: 13, style: _t(15, w: FontWeight.w700))]),
            Text('متصل دلوقتي', style: _t(11, c: _dim)),
          ])),
          const Icon(Icons.call, size: 19, color: _blue),
        ]),
      ),
      const Divider(height: 1, color: Color(0xFF1A2436)),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 12), children: [
        _bub('إزيك يا عبدو، عامل إيه؟', false),
        _bub('الحمد لله، إنت عامل إيه؟', true),
        _bub('تمام. هتيجي المذاكرة بكرة؟', false),
        _bub('أيوه، هجيب معايا الكتب', true),
      ])),
      Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12), padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          Text('اكتب رسالة', style: _t(13, c: _dim)),
          const Spacer(), Container(width: 30, height: 30, decoration: const BoxDecoration(color: _blue, shape: BoxShape.circle),
              child: const Icon(Icons.arrow_upward, size: 17, color: Colors.white)),
        ]),
      ),
    ]));

Widget _bub(String s, bool me) => Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 240),
        decoration: BoxDecoration(color: me ? _outBub : _inBub, borderRadius: BorderRadius.circular(18)),
        child: Text(s, style: _t(13.5)),
      ),
    );

Widget _profileScreen() => Container(color: _bg, child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 0), child: Row(children: [
        const Icon(Icons.arrow_back_ios_new, size: 18, color: _ink), const Spacer(), const Icon(Icons.more_horiz, size: 20, color: _dim),
      ])),
      const SizedBox(height: 18),
      _avatar(96, 'ع'),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        nameWithBadge('عبدو أحمد', kind: 'verified', badge: 18, style: _t(23, w: FontWeight.w800)),
      ]),
      const SizedBox(height: 6),
      Text('المحلة الكبرى · ثانوية عامة', style: _t(12.5, c: _dim)),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _stat('١٢٤٠', 'نقطة'), _stat('٨', 'أصحاب'), _stat('٣٢', 'يوم'),
      ]),
      const SizedBox(height: 18),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Row(children: [
        Expanded(child: Container(height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: _blue, borderRadius: BorderRadius.circular(14)),
            child: Text('ابعت رسالة', style: _t(13, w: FontWeight.w700)))),
        const SizedBox(width: 10),
        Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.share_outlined, size: 18, color: _ink)),
      ])),
    ]));

Widget _stat(String v, String l) => Column(children: [
      Text(v, style: _h(18)), const SizedBox(height: 2), Text(l, style: _t(11, c: _dim)),
    ]);

Widget _tabBody(int i) {
  if (i == 0) return _listScreen();
  if (i == 1) return _simple('الرئيسية', ['١٢٠ دقيقة مذاكرة النهاردة', '٥ أصحاب متاحين', 'تحدي الأسبوع: ٦٠٠ دقيقة']);
  if (i == 2) return _simple('الناس', ['منة الله', 'يوسف', 'سارة', 'كريم']);
  if (i == 3) return _simple('التحديات', ['تحدي المذاكرة', 'تحدي الرياضة']);
  return _profileScreen();
}

Widget _simple(String title, List<String> items) => Container(color: _bg, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 22, 18, 12), child: Text(title, style: _h(24))),
      for (final s in items)
        Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(16)),
            child: Text(s, style: _t(13.5))),
    ]));

Widget _tabBar(int active, {double pill = -1}) => Container(
      height: 64, color: const Color(0xFF0E1626),
      child: Stack(children: [
        if (pill >= 0) Positioned(left: 0, right: 0, bottom: 0, child: Align(alignment: Alignment.bottomLeft,
            child: Transform.translate(offset: Offset(pill * (_W / 5), 0),
                child: Container(width: _W / 5, height: 3, color: _blue)))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          for (var i = 0; i < 5; i++)
            Icon(const [Icons.chat_bubble_outline, Icons.home_outlined, Icons.people_outline, Icons.bolt_outlined, Icons.person_outline][i],
                size: 23, color: i == active ? _blue : _dim),
        ]),
      ]),
    );

Widget _sheet(double rise) => Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      decoration: const BoxDecoration(color: _card, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 42, height: 4, decoration: BoxDecoration(color: _dim.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        for (final s in ['تثبيت المحادثة', 'كتم الإشعارات', 'أرشفة الشات', 'حذف المحادثة'])
          Padding(padding: const EdgeInsets.symmetric(vertical: 13), child: Row(children: [
            const Icon(Icons.circle_outlined, size: 18, color: _dim), const SizedBox(width: 12),
            Text(s, style: _t(14)), const Spacer(),
          ])),
      ]),
    );

// ---------- الحركة ----------
Curve _curve(int style) => style == 0 ? Curves.easeOutCubic : (style == 1 ? Curves.easeInOutCubic : Curves.easeOutBack);

Widget _push(Widget from, Widget to, double p, int style, {Rect? heroFrom, Rect? heroTo}) {
  final e = _curve(style).transform(p.clamp(0.0, 1.0));
  if (style == 0) {
    return Stack(children: [
      Transform.translate(offset: Offset(-_W * 0.22 * e, 0), child: Opacity(opacity: 1 - 0.55 * e, child: from)),
      Transform.translate(offset: Offset(_W * (1 - e), 0), child: to),
    ]);
  }
  if (style == 2) {
    return Stack(children: [
      Transform.scale(scale: 1 + 0.05 * e, child: Opacity(opacity: (1 - e).clamp(0.0, 1.0), child: from)),
      Opacity(opacity: e.clamp(0.0, 1.0), child: Transform.scale(scale: 0.90 + 0.10 * e, child: to)),
    ]);
  }
  // هيرو: الكارت بيكبر من صف الشات لحد هيدر الحساب
  final a = heroFrom ?? const Rect.fromLTWH(16, 96, 46, 46);
  final b = heroTo ?? const Rect.fromLTWH(_W / 2 - 48, 60, 96, 96);
  final r = Rect.lerp(a, b, e)!;
  return Stack(children: [
    Opacity(opacity: 0.35 + 0.65 * e, child: to),
    Positioned.fromRect(rect: r, child: Container(
      decoration: BoxDecoration(color: const Color(0xFF243349), shape: BoxShape.circle,
          border: Border.all(color: _blue.withValues(alpha: 0.9), width: 2 * (1 - e) + 0.5)),
      alignment: Alignment.center,
      child: Text('أ', style: _h(r.width * 0.42)),
    )),
    if (e < 0.98) Positioned.fill(child: IgnorePointer(child: Opacity(opacity: 1 - e, child: from))),
  ]);
}

Widget _fill(Widget w) => Positioned.fill(child: w);

Widget _bar(int active, {double opacity = 1, double pillPos = -1}) => Positioned(
    left: 0, right: 0, bottom: 0,
    child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: _tabBar(active, pill: pillPos)));

Widget _frame(int style, double ms) {
  const pushDur = 240.0;
  const tabStart = 3050.0, tabDur = 170.0;
  const tabEnd = tabStart + tabDur * 4;
  const sheetStart = 3900.0, sheetDur = 320.0;

  if (ms < 500) {
    return Stack(children: [_fill(_listScreen()), _bar(0)]);
  }
  if (ms < 500 + pushDur) {
    final p = (ms - 500) / pushDur;
    return Stack(children: [
      _fill(_push(_listScreen(), _chatScreen(), p, style)),
      _bar(0, opacity: 1 - p),
    ]);
  }
  if (ms < 1350) return Stack(children: [_fill(_chatScreen())]);
  if (ms < 1350 + pushDur) {
    final p = (ms - 1350) / pushDur;
    return Stack(children: [
      _fill(_push(_chatScreen(), _listScreen(), p, style)),
      _bar(0, opacity: p),
    ]);
  }
  if (ms < 1900) return Stack(children: [_fill(_listScreen()), _bar(0)]);
  if (ms < 1900 + 300) {
    final p = (ms - 1900) / 300;
    return Stack(children: [
      _fill(_push(_listScreen(), _profileScreen(), p, style,
          heroFrom: const Rect.fromLTWH(16, 92, 46, 46), heroTo: const Rect.fromLTWH(_W / 2 - 48, 66, 96, 96))),
      _bar(0, opacity: 1 - p),
    ]);
  }
  if (ms < 2700) return Stack(children: [_fill(_profileScreen()), _bar(4)]);
  if (ms < 2700 + 300) {
    final p = (ms - 2700) / 300;
    return Stack(children: [
      _fill(_push(_profileScreen(), _listScreen(), p, style)),
      _bar(0, opacity: p),
    ]);
  }
  if (ms >= tabStart && ms < tabEnd) {
    final idx = ((ms - tabStart) / tabDur).floor().clamp(0, 3);
    final p = ((ms - tabStart) / tabDur) - idx;
    final e = Curves.easeOutCubic.transform(p);
    final a = _tabBody(idx), b = _tabBody(idx + 1);
    Widget body;
    if (style == 0) {
      body = Stack(children: [
        _fill(Opacity(opacity: 1 - e, child: Transform.translate(offset: Offset(-14 * e, 0), child: a))),
        _fill(Opacity(opacity: e, child: Transform.translate(offset: Offset(14 * (1 - e), 0), child: b))),
      ]);
    } else if (style == 2) {
      body = Stack(children: [
        _fill(Opacity(opacity: (1 - e).clamp(0.0, 1.0), child: Transform.scale(scale: 1 + 0.03 * e, child: a))),
        _fill(Opacity(opacity: e.clamp(0.0, 1.0), child: Transform.scale(scale: 0.96 + 0.04 * e, child: b))),
      ]);
    } else {
      body = Stack(children: [
        _fill(Opacity(opacity: 1 - e, child: a)),
        _fill(Opacity(opacity: e, child: b)),
      ]);
    }
    return Stack(children: [
      body,
      _bar(style == 1 ? (e < 0.5 ? idx : idx + 1) : idx + 1, pillPos: style == 1 ? idx + e : -1),
    ]);
  }
  if (ms < tabEnd) return Stack(children: [_fill(_tabBody(4)), _bar(4)]);
  if (ms < sheetStart + sheetDur) {
    final p = ((ms - sheetStart) / sheetDur).clamp(0.0, 1.0);
    final e = _curve(style).transform(p);
    return Stack(children: [
      _fill(_tabBody(4)), _bar(4),
      Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.45 * p))),
      Positioned(left: 0, right: 0, bottom: 0, child: Transform.translate(offset: Offset(0, 380 * (1 - e)), child: _sheet(e))),
    ]);
  }
  return Stack(children: [
    _fill(_tabBody(4)), _bar(4),
    Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.45))),
    Positioned(left: 0, right: 0, bottom: 0, child: _sheet(1)),
  ]);
}

Widget _labelled(int style, Widget child) => Stack(children: [
      child,
      Positioned(left: 12, top: 8, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(9)),
        child: Text('${style + 1}', style: const TextStyle(fontFamily: 'Noto Sans', fontSize: 13, color: _ink, fontWeight: FontWeight.w700)),
      )),
    ]);

void main() {
  const totalMs = 4600.0, dt = 1000 / 30;
  testWidgets('motion previews', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(_W, _H);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (var style = 0; style < 3; style++) {
      final dir = Directory('/tmp/motion/s${style + 1}');
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      dir.createSync(recursive: true);
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(width: _W, height: _H, child: _labelled(style, _frame(style, 0))),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 700));
      var i = 0;
      for (var ms = 0.0; ms < totalMs; ms += dt) {
        await tester.pumpWidget(RepaintBoundary(
          key: const ValueKey('shot'),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(width: _W, height: _H, child: _labelled(style, _frame(style, ms))),
          ),
        ));
        await tester.pump(Duration(milliseconds: 1));
        await tester.runAsync(() async {
          final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
          final img = await b.toImage(pixelRatio: 2);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/f${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
          img.dispose();
        });
        i++;
      }
      // ignore: avoid_print
      print('style ${style + 1}: $i frames');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
