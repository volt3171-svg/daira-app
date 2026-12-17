import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/screens/home.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const kInk = Color(0xFFF2F7F4);

Widget bg() => Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF070B0D)),
      Positioned(top: -180, right: -160, child: _glow(520, const Color(0xFFC9A063), 0.16)),
      Positioned(bottom: -320, left: -200, child: _glow(760, const Color(0xFF2FA98A), 0.18)),
    ]);

Widget _glow(double s, Color c, double a) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [c.withValues(alpha: a), c.withValues(alpha: a * 0.45), c.withValues(alpha: 0)], stops: const [0.0, 0.45, 1.0]),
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
  testWidgets('تحقق الزجاج: زر المساعد والحوار والشيت', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final nav = GlobalKey<NavigatorState>();
    late BuildContext ctx;

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: nav,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(builder: (c) {
            ctx = c;
            return Stack(children: [
              bg(),
              Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      GlassCard(padding: const EdgeInsets.all(16), child: Text('دايرتك دلوقتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk))),
                      const SizedBox(height: 12),
                      GlassBlur(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), child: Row(children: [
                        Icon(Icons.search_rounded, size: 20, color: kInk.withValues(alpha: 0.75)),
                        const SizedBox(width: 10),
                        Text('دوّر على حد، جروب، أو حاجة', style: TextStyle(fontSize: 13.5, color: kInk.withValues(alpha: 0.62))),
                      ])),
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () => showGlassDialog<void>(
                          context: c,
                          builder: (_) => AlertDialog(
                            title: const Text('تأكيد'),
                            content: const Text('هتحذف الرسالة دي؟'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c), child: const Text('لأ')),
                              TextButton(onPressed: () => Navigator.pop(c), child: const Text('احذف')),
                            ],
                          ),
                        ),
                        child: const Text('افتح حوار'),
                      ),
                      TextButton(
                        onPressed: () => showGlassSheet<void>(
                          context: c,
                          builder: (_) => Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('خيارات الرسالة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                              const SizedBox(height: 14),
                              for (final s in ['رد', 'نسخ', 'توجيه', 'حذف'])
                                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(s, style: TextStyle(fontSize: 14, color: kInk.withValues(alpha: 0.9)))),
                            ]),
                          ),
                        ),
                        child: const Text('افتح شيت'),
                      ),
                    ]),
                  ),
                ),
              ),
              const Positioned(left: 16, bottom: 40, child: AssistantButton()),
            ]);
          }),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'glass_check_home');

    await t.tap(find.text('افتح حوار'));
    await t.pumpAndSettle();
    await shoot(t, 'glass_check_dialog');

    await t.tap(find.text('لأ'));
    await t.pumpAndSettle();

    await t.tap(find.text('افتح شيت'));
    await t.pumpAndSettle();
    await shoot(t, 'glass_check_sheet');
    expect(ctx.mounted, isTrue);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
