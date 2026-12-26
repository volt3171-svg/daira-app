import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

/// تلات شدة زجاج، على نفس الشكل بالظبط. الاختلاف في السطح بس.
class G {
  final String name;
  final double sigma; // قوة الضباب
  final double fill; // تعبئة بيضاء
  final double rim; // سمك الإطار
  final double rimAlpha; // قوة الإطار
  final bool glow; // هالة حوالين السطح
  final bool sheen; // لمعة قطرية فوق السطح
  const G(this.name, {required this.sigma, required this.fill, required this.rim, required this.rimAlpha, this.glow = false, this.sheen = false});
}

const kBg = Color(0xFF070B0D);
const kInk = Color(0xFFF2F7F4);
const kSlate = Color(0xFF2FA98A);
const kGold = Color(0xFFC9A063);

class GlassBox extends StatelessWidget {
  final G g;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry pad;
  const GlassBox({super.key, required this.g, required this.child, this.radius = 22, this.pad = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: g.glow
            ? [
                BoxShadow(color: kSlate.withValues(alpha: 0.22), blurRadius: 26, spreadRadius: 1),
                BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6)),
              ]
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: g.sigma, sigmaY: g.sigma),
          child: Container(
            color: Colors.white.withValues(alpha: g.fill),
            child: Stack(children: [
              if (g.sheen)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          stops: const [0.0, 0.42, 1.0],
                          colors: [
                            Colors.white.withValues(alpha: 0.20),
                            Colors.white.withValues(alpha: 0.04),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _Rim(radius: radius, width: g.rim, alpha: g.rimAlpha)),
                ),
              ),
              Padding(padding: pad, child: child),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Rim extends CustomPainter {
  final double radius;
  final double width;
  final double alpha;
  _Rim({required this.radius, required this.width, required this.alpha});
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(width / 2), Radius.circular(radius));
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withValues(alpha: alpha),
        Colors.white.withValues(alpha: alpha * 0.22),
        Colors.white.withValues(alpha: alpha * 0.36),
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(rect);
    canvas.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _Rim o) => o.alpha != alpha || o.width != width;
}

/// خلفية: قاعدة غامقة + هالات أخضر وذهبي زي التطبيق.
class Bg extends StatelessWidget {
  const Bg({super.key});
  Widget _glow(double s, Color c, double a) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c.withValues(alpha: a), c.withValues(alpha: a * 0.45), c.withValues(alpha: 0)], stops: const [0.0, 0.45, 1.0]),
        ),
      );
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: kBg),
        Positioned(top: -180, right: -160, child: _glow(520, kGold, 0.16)),
        Positioned(bottom: -320, left: -200, child: _glow(760, kSlate, 0.18)),
        Positioned(top: 200, left: -280, child: _glow(600, kSlate, 0.08)),
      ]);
}

Widget iconCircle(G g, IconData icon, {double size = 44}) => GlassBox(
      g: g,
      radius: size / 2,
      child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.44, color: kInk)),
    );

Widget searchField(G g, String hint) => GlassBox(
      g: g,
      radius: 99,
      pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        Icon(Icons.search_rounded, size: 20, color: kInk.withValues(alpha: 0.75)),
        const SizedBox(width: 10),
        Text(hint, style: TextStyle(fontSize: 13.5, color: kInk.withValues(alpha: 0.62))),
      ]),
    );

/// الشريط السفلي الحقيقي بتاع التطبيق زي ما هو، مش من إعدادات الشدة.
Widget realTabBar() => DefaultTextStyle(
      style: const TextStyle(fontFamily: 'Tajawal', fontFamilyFallback: ['Noto Sans Arabic'], color: kInk),
      child: GlassTabBar(
      index: 0,
      onSelect: (_) {},
      items: const [
        GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
        GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'الشات'),
        GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'مذاكرة'),
        GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: 'كورة'),
        GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'حسابي'),
      ],
      ),
    );

Widget homeScreen(G g, String badge) => RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            const Positioned.fill(child: Bg()),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
                  children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('صباح الخير', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                          const SizedBox(height: 2),
                          Text('دايرة', style: TextStyle(fontSize: 11.5, color: kInk.withValues(alpha: 0.55))),
                        ]),
                      ),
                      iconCircle(g, Icons.notifications_none_rounded),
                    ]),
                    const SizedBox(height: 14),
                    searchField(g, 'دوّر على حد، جروب، أو حاجة'),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      for (final ic in [Icons.sports_soccer_rounded, Icons.menu_book_rounded, Icons.calendar_month_rounded, Icons.groups_rounded, Icons.place_rounded])
                        Column(children: [
                          iconCircle(g, ic, size: 50),
                          const SizedBox(height: 6),
                          Text(['كورة', 'مذاكرة', 'فعاليات', 'جروبات', 'أماكن'][[Icons.sports_soccer_rounded, Icons.menu_book_rounded, Icons.calendar_month_rounded, Icons.groups_rounded, Icons.place_rounded].indexOf(ic)],
                              style: TextStyle(fontSize: 10.5, color: kInk.withValues(alpha: 0.6))),
                        ]),
                    ]),
                    const SizedBox(height: 16),
                    GlassBox(
                      g: g,
                      pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('دايرتك دلوقتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                        const SizedBox(height: 4),
                        Text('مفيش حد شغال دلوقتي', style: TextStyle(fontSize: 12.5, color: kInk.withValues(alpha: 0.6))),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    GlassBox(
                      g: g,
                      pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text('اسأل مساعد دايرة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk))),
                          iconCircle(g, Icons.auto_awesome_rounded, size: 40),
                        ]),
                        const SizedBox(height: 4),
                        Text('لخّص درس، اسأل سؤال، أو اعمل خطة', style: TextStyle(fontSize: 12.5, color: kInk.withValues(alpha: 0.6))),
                        const SizedBox(height: 10),
                        Row(children: [
                          for (final c in ['لخّص لي درس', 'أسئلة تدريبية', 'خطة الأسبوع'])
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: GlassBox(
                                g: g,
                                radius: 99,
                                pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                child: Text(c, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kInk)),
                              ),
                            ),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: GlassBox(g: g, pad: const EdgeInsets.fromLTRB(14, 14, 14, 14), child: Row(children: [iconCircle(g, Icons.person_add_alt_1_rounded, size: 40), const SizedBox(width: 10), Text('ناقصنا لعب', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk))]))),
                      const SizedBox(width: 10),
                      Expanded(child: GlassBox(g: g, pad: const EdgeInsets.fromLTRB(14, 14, 14, 14), child: Row(children: [iconCircle(g, Icons.calendar_month_rounded, size: 40), const SizedBox(width: 10), Text('فعاليات', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk))]))),
                    ]),
                    const SizedBox(height: 12),
                    GlassBox(
                      g: g,
                      pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('يومك النهاردة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                        const SizedBox(height: 4),
                        Text('مفيش حاجة متحددة النهاردة', style: TextStyle(fontSize: 12.5, color: kInk.withValues(alpha: 0.6))),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: realTabBar()),
            Positioned(left: 16, bottom: 128, child: iconCircle(g, Icons.auto_awesome_rounded, size: 58)),
            Positioned(
              right: 16,
              bottom: 112,
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: kGold, shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)]),
                child: Text(badge, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF14110A))),
              ),
            ),
          ]),
        ),
      ),
    );

Widget chatsScreen(G g, String badge) => RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            const Positioned.fill(child: Bg()),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
                  children: [
                    Row(children: [
                      Expanded(child: Text('الشات', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kInk))),
                      iconCircle(g, Icons.edit_rounded),
                    ]),
                    const SizedBox(height: 14),
                    searchField(g, 'دوّر في الشات'),
                    const SizedBox(height: 14),
                    GlassBox(
                      g: g,
                      pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Column(children: [
                        for (final r in [
                          ['محمد سامي', 'هتيجي التمرين النهاردة؟', 'دلوقتي'],
                          ['جروب مذاكرة الفرقة التانية', 'سارة: أنا هجيب الملخص', 'الصبح'],
                          ['ياسين', 'تمام، نتقابل قدام الجامعة', 'أمبارح'],
                          ['نادي الكورة', 'كريم: الميعاد اتغير لـ ٧', 'أمبارح'],
                          ['هبة', 'ميرسي يا محمد', 'الاثنين'],
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
                                alignment: Alignment.center,
                                child: Text(r[0].characters.first, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk.withValues(alpha: 0.85))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(r[0], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
                                  const SizedBox(height: 3),
                                  Text(r[1], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: kInk.withValues(alpha: 0.58))),
                                ]),
                              ),
                              const SizedBox(width: 8),
                              Text(r[2], textDirection: TextDirection.ltr, style: TextStyle(fontSize: 11, color: kInk.withValues(alpha: 0.45))),
                            ]),
                          ),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: realTabBar()),
            Positioned(
              right: 16,
              bottom: 112,
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: kGold, shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)]),
                child: Text(badge, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF14110A))),
              ),
            ),
          ]),
        ),
      ),
    );

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  testWidgets('تلات شدة زجاج', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    const looks = [
      G('خفيف', sigma: 5, fill: 0.045, rim: 1, rimAlpha: 0.26),
      G('متلج', sigma: 26, fill: 0.115, rim: 1.2, rimAlpha: 0.46),
      G('هالة ولمعة', sigma: 14, fill: 0.07, rim: 1.4, rimAlpha: 0.40, glow: true, sheen: true),
    ];
    for (var i = 0; i < looks.length; i++) {
      await t.pumpWidget(homeScreen(looks[i], '${i + 1}'));
      await t.pump(const Duration(milliseconds: 220));
      await shoot(t, 'glass_home_${i + 1}');
      await t.pumpWidget(chatsScreen(looks[i], '${i + 1}'));
      await t.pump(const Duration(milliseconds: 220));
      await shoot(t, 'glass_chats_${i + 1}');
    }
  }, timeout: const Timeout(Duration(seconds: 60)));
}
