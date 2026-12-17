import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const kInk = Color(0xFFF2F7F4);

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
      Positioned(top: -180, right: -160, child: _glow(520, const Color(0xFFC9A063), 0.16)),
      Positioned(bottom: -320, left: -200, child: _glow(760, const Color(0xFF2FA98A), 0.18)),
    ]);

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

Widget page({required Widget body, required String badge}) => RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            bg(),
            Scaffold(backgroundColor: Colors.transparent, body: SafeArea(child: body)),
            Positioned(
              right: 16,
              bottom: 190,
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
  testWidgets('الأزرار الأساسية أبيض في الزجاج', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    // شاشة زي إنشاء جروب: حقول + زر كبير تحت
    await t.pumpWidget(page(badge: '1', body: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('جروب جديد', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
        const SizedBox(height: 16),
        GlassCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('اسم الجروب', style: TextStyle(fontSize: 12, color: kInk.withValues(alpha: 0.6))),
          const SizedBox(height: 6),
          TextField(decoration: const InputDecoration(hintText: 'مثال: مذاكرة الفرقة التانية')),
        ])),
        const SizedBox(height: 12),
        GlassCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('وصف قصير', style: TextStyle(fontSize: 12, color: kInk.withValues(alpha: 0.6))),
          const SizedBox(height: 6),
          TextField(decoration: const InputDecoration(hintText: 'بنذاكر إيه وإمتى')),
        ])),
        const Spacer(),
        SizedBox(height: 50, child: ElevatedButton(
          style: primaryButtonStyle(),
          onPressed: () {},
          child: const Text('اعمل الجروب', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        )),
        const SizedBox(height: 10),
        SizedBox(height: 50, child: ElevatedButton(
          style: primaryButtonStyle(),
          onPressed: null,
          child: const Text('مش متاح دلوقتي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        )),
      ]),
    )));
    await t.pump(const Duration(milliseconds: 250));
    await shoot(t, 'glass_primary_1');

    // زر شراء بشكل كبسولة + زر أساسي من الثيم (FilledButton)
    await t.pumpWidget(page(badge: '2', body: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('المتجر', style: TextStyle(fontFamily: 'Tajawal', fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
        const SizedBox(height: 16),
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('إطار بروفايل ذهبي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 6),
          Text('٣٠٠ نقطة', style: TextStyle(fontSize: 12.5, color: kInk.withValues(alpha: 0.65))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(
            style: primaryButtonStyle(radius: BorderRadius.circular(99)),
            onPressed: () {},
            child: const Text('اشتري بـ ٣٠٠'),
          )),
        ])),
        const SizedBox(height: 12),
        GlassCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('إطار نيون', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 6),
          Text('ناقصك ٥٠ نقطة', style: TextStyle(fontSize: 12.5, color: kInk.withValues(alpha: 0.65))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(
            style: primaryButtonStyle(radius: BorderRadius.circular(99), disabledBg: Colors.white.withValues(alpha: .07), disabledFg: const Color(0xFF8A93A6)),
            onPressed: null,
            child: const Text('ناقصك ٥٠'),
          )),
        ])),
        const Spacer(),
        SizedBox(height: 56, child: FilledButton(onPressed: () {}, child: const Text('زر من الثيم'))),
      ]),
    )));
    await t.pump(const Duration(milliseconds: 250));
    await shoot(t, 'glass_primary_2');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
