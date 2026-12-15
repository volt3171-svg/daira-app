import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/daily_message.dart';
import 'package:app/screens/daily_verse.dart';
import 'package:app/widgets.dart' show AppBackground;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/screens/daily_verse.dart' show kQuranFont;
import '_harness.dart';

class _FitProbe {
  static double fit(String text) {
    for (double s = 20; s >= 13; s -= 0.5) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontFamily: kQuranFont, fontSize: s, height: 2.05)),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        maxLines: 40,
      )..layout(maxWidth: 328);
      final n = tp.computeLineMetrics().length;
      tp.dispose();
      if (n <= 4) return s;
    }
    return 13;
  }
}

Future<void> loadQuranFont() async {
  final loader = FontLoader('AmiriQuran');
  loader.addFont(Future.value(
      ByteData.sublistView(File('assets/fonts/AmiriQuran-Regular.ttf').readAsBytesSync())));
  await loader.load();
}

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
                Row(children: [
                  Expanded(child: Text('مساء الخير', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 8),
                  const SizedBox(width: 42, height: 42, child: Icon(Icons.notifications_none_rounded, size: 20)),
                ]),
                const SizedBox(height: 10),
                DailyVerseLine(key: ValueKey(time.millisecondsSinceEpoch), clock: () => time, deck: deck),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(18)),
                  child: const Text('دايرتك دلوقتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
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

class _DecoratedVerseProbe {
  static double size(String text) => _FitProbe.fit(text);
}

void main() {
  testWidgets('آية اليوم في الهوم — آية طويلة وآية عادية', (t) async {
    await loadPreviewFonts();
    await loadQuranFont();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final deck = (await t.runAsync(DailyMessages.load))!;
    final sizes = <double, int>{};
    for (final v in deck.items) {
      final z = _DecoratedVerseProbe.size(v.text);
      sizes[z] = (sizes[z] ?? 0) + 1;
    }
    debugPrint('SIZES: ${sizes.entries.map((e) => "${e.key}:${e.value}").join(", ")}');
    final long = deck.items.firstWhere((v) => v.surah == 'التحريم' && v.verse == 8);
    final longIdx = deck.items.indexOf(long);
    final longDay = DateTime(2026, 12, 12).add(Duration(days: longIdx));
    await t.pumpWidget(page(deck, longDay));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'home_verse_long');

    final short = deck.items.firstWhere((v) => v.surah == 'الشرح' && v.verse == 5);
    final shortIdx = deck.items.indexOf(short);
    final shortDay = DateTime(2026, 12, 12).add(Duration(days: shortIdx));
    await t.pumpWidget(page(deck, shortDay));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'home_verse_short');
  }, timeout: const Timeout(Duration(seconds: 40)));
}
