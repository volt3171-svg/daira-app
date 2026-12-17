import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

/// النص بره الأسطح بس هو اللي بيتحدد لونه؛ جوه الأسطح بياخد الحبر الغامق من GlassInk.
const kPageInk = Color(0xFFF2F7F4);

Widget _glow(double s, Color c, double a) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [c.withValues(alpha: a), c.withValues(alpha: a * 0.45), c.withValues(alpha: 0)], stops: const [0.0, 0.45, 1.0]),
      ),
    );

Widget bg() => Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF070B0D)),
      Positioned(top: -180, right: -160, child: _glow(520, const Color(0xFFC9A063), 0.14)),
      Positioned(bottom: -320, left: -200, child: _glow(760, const Color(0xFFFFFFFF), 0.10)),
    ]);

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

Widget iconCircle(IconData icon, {double size = 44}) => GlassBlur(
      radius: size / 2,
      child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.44)),
    );

Widget searchField(String hint) => GlassBlur(
      radius: 99,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        const Icon(Icons.search_rounded, size: 20),
        const SizedBox(width: 10),
        Text(hint, style: const TextStyle(fontSize: 13.5)),
      ]),
    );

Widget page({required Widget body, required String badge}) => RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            bg(),
            Scaffold(backgroundColor: Colors.transparent, body: SafeArea(bottom: false, child: body)),
            Positioned(
              right: 16,
              bottom: 26,
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Color(0xFFC8A464), shape: BoxShape.circle),
                child: Text(badge, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF14110A))),
              ),
            ),
          ]),
        ),
      ),
    );

void main() {
  testWidgets('زجاج أبيض: الرئيسية والمتجر', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    await t.pumpWidget(page(badge: '1', body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
      children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              Text('صباح الخير', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kPageInk)),
              SizedBox(height: 2),
              Text('دايرة', style: TextStyle(fontSize: 11.5, color: Color(0xFF9AA3AE))),
            ]),
          ),
          iconCircle(Icons.notifications_none_rounded),
        ]),
        const SizedBox(height: 14),
        searchField('دوّر على حد، جروب، أو حاجة'),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final e in [
            [Icons.sports_soccer_rounded, 'كورة'],
            [Icons.menu_book_rounded, 'مذاكرة'],
            [Icons.calendar_month_rounded, 'فعاليات'],
            [Icons.groups_rounded, 'جروبات'],
            [Icons.place_rounded, 'أماكن'],
          ])
            Column(children: [
              iconCircle(e[0] as IconData, size: 50),
              const SizedBox(height: 6),
              Text(e[1] as String, style: const TextStyle(fontSize: 10.5, color: Color(0xFFB9C0C9))),
            ]),
        ]),
        const SizedBox(height: 16),
        GlassCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('دايرتك دلوقتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          SizedBox(height: 4),
          Text('مفيش حد شغال دلوقتي', style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6472))),
        ])),
        const SizedBox(height: 12),
        GlassCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('اسأل مساعد دايرة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
            iconCircle(Icons.auto_awesome_rounded, size: 40),
          ]),
          const SizedBox(height: 4),
          const Text('لخّص درس، اسأل سؤال، أو اعمل خطة', style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6472))),
          const SizedBox(height: 10),
          Row(children: [
            for (final c in ['لخّص لي درس', 'أسئلة تدريبية', 'خطة الأسبوع'])
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Container(decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.black.withValues(alpha: 0.12))), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Text(c, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
              ),
          ]),
        ])),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: GlassCard(padding: const EdgeInsets.all(14), child: Row(children: [iconCircle(Icons.person_add_alt_1_rounded, size: 40), const SizedBox(width: 10), const Text('ناقصنا لعب', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))]))),
          const SizedBox(width: 10),
          Expanded(child: GlassCard(padding: const EdgeInsets.all(14), child: Row(children: [iconCircle(Icons.calendar_month_rounded, size: 40), const SizedBox(width: 10), const Text('فعاليات', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))]))),
        ]),
        const SizedBox(height: 12),
        GlassCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('يومك النهاردة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          SizedBox(height: 4),
          Text('مفيش حاجة متحددة النهاردة', style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6472))),
        ])),
      ],
    )));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'glass_white_home');

    await t.pumpWidget(page(badge: '2', body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
      children: [
        const Text('المتجر', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kPageInk)),
        const SizedBox(height: 14),
        searchField('دوّر على حاجة في المتجر'),
        const SizedBox(height: 14),
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('إطار بروفايل ذهبي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('٣٠٠ نقطة', style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6472))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(style: primaryButtonStyle(radius: BorderRadius.circular(99)), onPressed: () {}, child: const Text('اشتري بـ ٣٠٠'))),
        ])),
        const SizedBox(height: 12),
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('إطار نيون', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('ناقصك ٥٠ نقطة', style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6472))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(style: primaryButtonStyle(radius: BorderRadius.circular(99)), onPressed: null, child: const Text('ناقصك ٥٠'))),
        ])),
      ],
    )));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'glass_white_store');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
