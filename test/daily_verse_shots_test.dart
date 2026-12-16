import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/daily_message.dart';
import 'package:app/screens/daily_verse.dart';
import 'package:app/widgets.dart' show AppBackground;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Widget page(DailyMessages deck, DateTime time) => RepaintBoundary(
  key: const ValueKey('shot'),
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: harnessTheme(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: AppBackground(
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('صباح الخير', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      DailyVerseLine(key: ValueKey(time.millisecondsSinceEpoch), clock: () => time, deck: deck),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(width: 42, height: 42, child: Icon(Icons.notifications_none_rounded, size: 20)),
                ]),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(18)),
                  child: const Text('دايرتك دلوقتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(18)),
                  child: const Text('اسأل مساعد دايرة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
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
  testWidgets('صور آية اليوم من القايمة الجديدة', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final deck = (await t.runAsync(DailyMessages.load))!;
    Future<void> one(int ayah, String name) async {
      final idx = deck.items.indexWhere((x) => x.verse == ayah);
      final day = DateTime(2026, 12, 12).add(Duration(days: idx));
      await t.pumpWidget(page(deck, day));
      await t.pump(const Duration(milliseconds: 200));
      await shoot(t, name);
      debugPrint('SHOT $name -> ${deck.items[idx].surah} ${deck.items[idx].verse}');
    }
    await one(3, 'verse_a_33_3');
    await one(153, 'verse_b_2_153');
    await one(58, 'verse_c_51_58');
  }, timeout: const Timeout(Duration(seconds: 40)));
}
