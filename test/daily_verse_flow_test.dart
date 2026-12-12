import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/daily_message.dart';
import 'package:app/screens/daily_verse.dart';
import 'package:app/widgets.dart' show AppBackground;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Widget _home(DailyMessages deck, DateTime time) => RepaintBoundary(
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مساء الخير',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      DailyVerseLine(clock: () => time, deck: deck),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.notifications_none_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
  final box = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final image = await box.toImage(pixelRatio: 2);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  image.dispose();
});

void main() {
  testWidgets('home verse line shows the plain verse and its source', (
    t,
  ) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final time = DateTime.utc(2026, 12, 12, 19);
    final deck = (await t.runAsync(DailyMessages.load))!;
    final item = deck.at(time)!;
    expect(deck.items.length, greaterThanOrEqualTo(300));
    expect(deck.items.map((v) => v.text).toSet(), hasLength(deck.items.length));
    expect(deck.at(time.add(Duration(days: deck.items.length))), same(item));
    await t.pumpWidget(_home(deck, time));
    await t.pumpAndSettle();
    expect(find.text(item.text), findsOneWidget);
    expect(find.text('\uFD3F${item.text}\uFD3E'), findsNothing);
    expect(find.textContaining('سورة ${item.surah}'), findsOneWidget);
    expect(find.text('آية اليوم'), findsNothing);
    await _shoot(t, '/tmp/daira-verse-v139.png');
    await t.tap(find.textContaining('سورة ${item.surah}'));
    await t.pumpAndSettle();
    expect(find.text('Tanzil Project'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });

  testWidgets('longest verse in the deck still lays out at 360dp', (
    t,
  ) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final deck = (await t.runAsync(DailyMessages.load))!;
    final longest = deck.items.reduce(
      (a, b) => b.text.length > a.text.length ? b : a,
    );
    final offset = deck.items.indexOf(longest);
    final day = DateTime.utc(2026, 12, 12, 12 + 24 * offset + 2);
    expect(deck.at(day), same(longest));
    await t.pumpWidget(_home(deck, day));
    await t.pumpAndSettle();
    expect(find.text(longest.text), findsOneWidget);
    await _shoot(t, '/tmp/daira-verse-v139-long.png');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
