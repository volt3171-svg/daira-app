import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:app/daily_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

/// نفس الشكل بالظبط، الاختلاف في الألوان والزينة بس.
class Look {
  final String greeting;
  final List<Color> bg;
  final Color card;
  final Color accent;
  final Color gold;
  final Color ink;
  final bool crescent;
  final bool fullMoon;
  final int stars;
  final bool lanterns;
  const Look({
    required this.greeting,
    required this.bg,
    required this.card,
    required this.accent,
    required this.gold,
    required this.ink,
    this.crescent = false,
    this.fullMoon = false,
    this.stars = 0,
    this.lanterns = false,
  });
}

/// فانوس ذهبي بسيط: علاقة وخيط وجسم وفانوس صغير جواه.
void drawLantern(Canvas canvas, Offset c, double s, Color gold, {double alpha = 0.95}) {
  final p = Paint()
    ..color = gold.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3 * s;
  final cord = Paint()
    ..color = gold.withValues(alpha: alpha * 0.75)
    ..strokeWidth = 1.1 * s;
  canvas.drawLine(c.translate(0, -13 * s), c.translate(0, -7 * s), cord);
  canvas.drawCircle(c.translate(0, -15 * s), 1.2 * s, Paint()..color = gold.withValues(alpha: alpha));
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 13 * s, height: 18 * s), Radius.circular(4 * s)),
    p,
  );
  canvas.drawLine(c.translate(-6 * s, -9 * s), c.translate(6 * s, -9 * s), p);
  canvas.drawCircle(c.translate(0, 0), 2.4 * s, Paint()..color = gold.withValues(alpha: alpha * 0.9));
}

class BgPainter extends CustomPainter {
  final Look look;
  BgPainter(this.look);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: look.bg,
        ).createShader(r),
    );

    final gold = look.gold;
    final c = Offset(size.width * 0.27, size.height * 0.100);
    const rad = 21.0;

    if (look.crescent) {
      final outer = Path()..addOval(Rect.fromCircle(center: c, radius: rad));
      final bite = Path()..addOval(Rect.fromCircle(center: c.translate(9, -6), radius: rad * 0.94));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, bite), Paint()..color = gold.withValues(alpha: 0.24));
    }
    if (look.fullMoon) {
      final glow = Rect.fromCircle(center: c, radius: rad * 2.6);
      canvas.drawCircle(
        c,
        rad * 2.6,
        Paint()
          ..shader = RadialGradient(colors: [gold.withValues(alpha: 0.16), gold.withValues(alpha: 0.0)]).createShader(glow),
      );
      canvas.drawCircle(c, rad, Paint()..color = const Color(0xFFF6E7C2).withValues(alpha: 0.62));
      canvas.drawCircle(c, rad, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = gold.withValues(alpha: 0.55));
      canvas.drawCircle(c.translate(-6, -5), rad * 0.20, Paint()..color = gold.withValues(alpha: 0.13));
      canvas.drawCircle(c.translate(5, 7), rad * 0.13, Paint()..color = gold.withValues(alpha: 0.11));
    }

    final rnd = math.Random(11);
    final star = Paint()..color = gold.withValues(alpha: 0.32);
    for (var i = 0; i < look.stars; i++) {
      final dx = size.width * (0.05 + rnd.nextDouble() * 0.45);
      final dy = size.height * (0.030 + rnd.nextDouble() * 0.125);
      canvas.drawCircle(Offset(dx, dy), rnd.nextDouble() * 1.3 + 0.6, star);
    }

    if (look.lanterns) {
      drawLantern(canvas, Offset(size.width * 0.115, size.height * 0.110), 1.0, gold, alpha: 0.85);
    }
  }

  @override
  bool shouldRepaint(covariant BgPainter old) => old.look != look;
}

/// الفاصل الذهبي اللي فوق الآية، ولو الفانوس مطلوب بيبقى جنبه.
class Ornament extends StatelessWidget {
  final Look look;
  const Ornament(this.look, {super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(140, 22), painter: _Orn(look));
}

class _Orn extends CustomPainter {
  final Look look;
  _Orn(this.look);
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final gold = look.gold;
    final line = Paint()
      ..color = gold.withValues(alpha: 0.55)
      ..strokeWidth = 0.9;
    canvas.drawLine(Offset(0, cy), Offset(size.width * 0.5 - 14, cy), line);
    canvas.drawLine(Offset(size.width * 0.5 + 14, cy), Offset(size.width, cy), line);
    final c = Offset(size.width * 0.5, cy);
    canvas.drawCircle(c, 5.4, Paint()..color = gold);
    canvas.drawCircle(c.translate(2.4, -1.2), 4.6, Paint()..color = look.bg.first);
    if (look.lanterns) drawLantern(canvas, Offset(size.width * 0.5 + 38, cy), 1.0, gold);
  }

  @override
  bool shouldRepaint(covariant _Orn old) => old.look != look;
}

Widget page(Look l, DailyMessage verse, String badge) => RepaintBoundary(
  key: const ValueKey('shot'),
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: harnessTheme(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: BgPainter(l))),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.greeting, style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: l.ink)),
                      const SizedBox(height: 4),
                      Ornament(l),
                      const SizedBox(height: 6),
                      Text(verse.text, textDirection: TextDirection.rtl,
                          style: TextStyle(fontFamily: 'Noto Sans Arabic', fontSize: 14, height: 1.75, color: l.ink)),
                      const SizedBox(height: 3),
                      Text('سورة ${verse.surah}، آية ${verse.verse}', textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 11, color: l.ink.withValues(alpha: 0.55), height: 1.35)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: l.card.withValues(alpha: 0.6), shape: BoxShape.circle, border: Border.all(color: l.accent.withValues(alpha: 0.28))),
                    child: Icon(Icons.notifications_none_rounded, size: 20, color: l.ink),
                  ),
                ]),
                const SizedBox(height: 16),
                _card(l, title: 'دايرتك دلوقتي', sub: 'مفيش حد شغال دلوقتي'),
                _card(l, title: 'اسأل مساعد دايرة', sub: 'لخّص درس، اسأل سؤال، أو اعمل خطة', icon: Icons.auto_awesome_rounded, chips: ['لخّص لي درس', 'أسئلة تدريبية', 'خطة الأسبوع']),
                Row(children: [
                  Expanded(child: _card(l, title: 'ناقصنا لعب', icon: Icons.person_add_alt_1_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: _card(l, title: 'فعاليات', icon: Icons.calendar_month_rounded)),
                ]),
                Row(children: [
                  Expanded(child: _card(l, title: 'احجز كورة', icon: Icons.sports_soccer_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: _card(l, title: 'غرفة مذاكرة', icon: Icons.menu_book_rounded)),
                ]),
                _card(l, title: 'يومك النهاردة', sub: 'مفيش حاجة متحددة النهاردة'),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 20,
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: l.gold, shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)]),
            child: Text(badge, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF14110A))),
          ),
        ),
      ]),
    ),
  ),
);

Widget _card(Look l, {required String title, String? sub, IconData? icon, List<String> chips = const []}) => Container(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
  decoration: BoxDecoration(
    color: l.card.withValues(alpha: 0.78),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: l.accent.withValues(alpha: 0.20)),
  ),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Expanded(child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: l.ink))),
      if (icon != null)
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: l.accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(13)),
          child: Icon(icon, size: 20, color: l.accent),
        ),
    ]),
    if (sub != null) ...[
      const SizedBox(height: 4),
      Text(sub, style: TextStyle(fontSize: 12.5, color: l.ink.withValues(alpha: 0.62))),
    ],
    if (chips.isNotEmpty) ...[
      const SizedBox(height: 10),
      Row(children: [
        for (final c in chips)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: l.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: Text(c, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: l.ink)),
            ),
          ),
      ]),
    ],
  ]),
);

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
  final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  final img = await box.toImage(pixelRatio: 3);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
});

void main() {
  testWidgets('تلات أشكال رمضان', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final deck = (await t.runAsync(DailyMessages.load))!;
    final verse = deck.items.firstWhere((v) => v.surah == 'الأحزاب' && v.verse == 3);

    const looks = [
      // 1 دافئ: أخضر غامق وذهبي
      Look(
        greeting: 'رمضان كريم',
        bg: [Color(0xFF06170F), Color(0xFF0D2C1C), Color(0xFF071A11)],
        card: Color(0xFF123020),
        accent: Color(0xFFD9A94E),
        gold: Color(0xFFE3B863),
        ink: Color(0xFFF8F1E2),
        crescent: true,
        stars: 12,
        lanterns: true,
      ),
      // 2 ليل: كحلي غامق وذهبي
      Look(
        greeting: 'رمضان كريم',
        bg: [Color(0xFF090A1E), Color(0xFF171438), Color(0xFF0A0A20)],
        card: Color(0xFF1C1A40),
        accent: Color(0xFF9B8BE8),
        gold: Color(0xFFE8C878),
        ink: Color(0xFFF2F0FF),
        fullMoon: true,
        stars: 20,
        lanterns: true,
      ),
      // 3 نفس ألوان التطبيق الحالية، زينة بس
      Look(
        greeting: 'رمضان كريم',
        bg: [Color(0xFF0E1119), Color(0xFF101A17), Color(0xFF0E1119)],
        card: Color(0xFF1B2030),
        accent: Color(0xFF1FA37B),
        gold: Color(0xFFC8A464),
        ink: Color(0xFFF4FBF7),
        crescent: true,
        stars: 11,
        lanterns: true,
      ),
    ];
    const badges = ['1', '2', '3'];
    for (var i = 0; i < looks.length; i++) {
      await t.pumpWidget(page(looks[i], verse, badges[i]));
      await t.pump(const Duration(milliseconds: 200));
      await shoot(t, 'ramadan_pick_${i + 1}');
    }
  }, timeout: const Timeout(Duration(seconds: 40)));
}
