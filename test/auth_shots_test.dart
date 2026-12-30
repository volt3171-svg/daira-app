import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '_harness.dart';

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  late AppState s;

  Future<void> boot(WidgetTester t) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    s = AppState()..prefs = prefs..ready = true;
    s.appearance = 2;
    s.setGlass(true);
    t.view.physicalSize = const Size(1080, 2191);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Widget app(Widget child) => RepaintBoundary(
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
            home: Directionality(textDirection: TextDirection.rtl, child: child),
          ),
        ),
      );

  testWidgets('الدخول بعد شيل جوجل', (t) async {
    await boot(t);
    await t.pumpWidget(app(const AuthScreen()));
    await t.pump(const Duration(milliseconds: 1600));
    await shoot(t, 'auth_login_nogoogle');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('التسجيل بعد شيل جوجل', (t) async {
    await boot(t);
    await t.pumpWidget(app(const AuthScreen(debugRegister: true)));
    await t.pump(const Duration(milliseconds: 1600));
    await shoot(t, 'auth_register_nogoogle_top');
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -420));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'auth_register_nogoogle_bottom');
  }, timeout: const Timeout(Duration(seconds: 90)));
}
