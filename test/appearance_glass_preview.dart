// معاينة شاشة «شكل التطبيق» على 360dp: زجاج مختار، وبعدين الشكل العادي الداكن.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:app/glass_theme.dart';
import '_harness.dart';

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  for (final glass in [true, false]) {
    testWidgets('شكل التطبيق زجاج=$glass', (tester) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final s = AppState()
        ..me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo'}
        ..prefs = prefs
        ..ready = true;
      s.appearance = 2;
      s.setGlass(glass);
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(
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
              child: GlassBackground(child: AppearanceScreen()),
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await _shoot(tester, '/tmp/look-${glass ? "glass" : "normal"}.png');
    });
  }
}
