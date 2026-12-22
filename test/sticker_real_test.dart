import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import '_harness.dart';

/// يفتح شيت الستيكرات الحقيقي (نفس اللي في الشات)، يصوّره، ويدوس على ستيكر
/// ويتأكد إن الكود اللي رجع هو كود الستيكر اللي اتلمس.
void main() {
  testWidgets('real sticker sheet opens, renders and returns a code', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    String? picked;
    final s = AppState();
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(builder: (c) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => stickerSheet(c, (code) => picked = code),
                  child: const Text('open'),
                ),
              ),
            )),
          ),
        ),
      ),
    ));

    await t.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }

    expect(find.byType(GridView), findsOneWidget, reason: 'شيت الستيكرات فتح');
    expect(find.byType(Image), findsWidgets, reason: 'الشبكة فيها ستيكرات');
    expect(find.image(const AssetImage('assets/stickers/01.png')), findsOneWidget, reason: 'أول ستيكر = bear_01');

    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final img = (e.widget as Image).image;
        await precacheImage(img, e);
      }
    });
    await t.pump(const Duration(milliseconds: 200));

    await t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final shot = await box.toImage(pixelRatio: 2);
      final png = await shot.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/sticker_sheet_real.png').writeAsBytesSync(png!.buffer.asUint8List());
    });

    await t.tap(find.byType(Image).first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(picked, 'bear_01', reason: 'الستيكر اللي اتلمس هو اللي بيتبعت');
  }, timeout: const Timeout(Duration(seconds: 90)));
}
