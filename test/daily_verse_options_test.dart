import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/daily_message.dart';
import 'package:app/widgets.dart' show AppBackground;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const double kWidth = 360 - 32; // عرض الصفحة ناقص حشو ١٦ من كل ناحية

Future<void> loadQuranFont() async {
  final loader = FontLoader('AmiriQuran');
  loader.addFont(Future.value(
      ByteData.sublistView(File('assets/fonts/AmiriQuran-Regular.ttf').readAsBytesSync())));
  await loader.load();
}

double fitSize(String text, int maxLines, {double hi = 20, double lo = 8}) {
  for (double s = hi; s >= lo; s -= 0.5) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: 'AmiriQuran', fontSize: s, height: 2.05),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 40,
    )..layout(maxWidth: kWidth);
    final lines = tp.computeLineMetrics().length;
    tp.dispose();
    if (lines <= maxLines) return s;
  }
  return lo;
}

Widget card({
  required String text,
  required String surah,
  required int ayah,
  required String caption,
  double size = 20,
  int? maxLines,
  bool fade = false,
  bool readMore = false,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: const Color(0x3322C08A), borderRadius: BorderRadius.circular(8)),
        child: Text(caption, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(height: 12),
      Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        maxLines: maxLines,
        overflow: fade ? TextOverflow.fade : TextOverflow.clip,
        style: TextStyle(fontFamily: 'AmiriQuran', fontSize: size, height: 2.05),
      ),
      if (readMore) ...[
        const SizedBox(height: 2),
        const Text('اقرأ الآية كاملة', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4FD1A5))),
      ],
      const SizedBox(height: 8),
      Text('سورة $surah · آية $ayah', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
          style: const TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w700, color: Color(0xFF8A93A3))),
    ],
  );
}

Widget page(Widget verse, {String greeting = 'مساء الخير'}) => RepaintBoundary(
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
                Row(children: [
                  Expanded(child: Text(greeting, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 8),
                  const SizedBox(width: 42, height: 42, child: Icon(Icons.notifications_none_rounded, size: 20)),
                ]),
                const SizedBox(height: 12),
                verse,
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
  testWidgets('خيارات الآية الطويلة', (t) async {
    await loadPreviewFonts();
    await loadQuranFont();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final deck = (await t.runAsync(DailyMessages.load))!;
    final long = deck.items.firstWhere((v) => v.surah == 'التحريم' && v.verse == 8);
    final s2 = fitSize(long.text, 2);
    final s4 = fitSize(long.text, 4);
    debugPrint('SIZE for 2 lines: $s2');
    debugPrint('SIZE for 4 lines: $s4');
    debugPrint('SIZE 20 lines: ${fitSize(long.text, 40)}');

    // ١: سطرين بحجم مقروء + تلاشي + اقرأ الآية كاملة
    await t.pumpWidget(page(card(text: long.text, surah: long.surah!, ayah: long.verse!,
        caption: '١ — سطرين، والباقي بيتلاشى مع «اقرأ الآية كاملة»', size: 20, maxLines: 2, fade: true, readMore: true)));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'verse_option_1');

    // ٢: سطرين بحجم مصغّر لآخر حد
    await t.pumpWidget(page(card(text: long.text, surah: long.surah!, ayah: long.verse!,
        caption: '٢ — سطرين بحجم مصغّر', size: s2, maxLines: 2)));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'verse_option_2');

    // ٣: أربع سطور والآية كاملة
    await t.pumpWidget(page(card(text: long.text, surah: long.surah!, ayah: long.verse!,
        caption: '٣ — أربع سطور والآية كاملة', size: s4, maxLines: 4)));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'verse_option_3');
  }, timeout: const Timeout(Duration(seconds: 40)));
}
