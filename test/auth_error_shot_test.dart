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
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  testWidgets('شاشة التسجيل مع خطأ «مفيش نت» وزر إعادة محاولة', (t) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = AppState()..prefs = prefs..ready = true;
    s.appearance = 2;
    s.setGlass(true);
    t.view.physicalSize = const Size(1080, 2191);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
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
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: AuthScreen(
              debugRegister: true,
              debugError: 'مفيش نت عندك. اتأكد من الاتصال بالإنترنت وجرب تاني.',
              debugErrCode: 'no_internet',
            ),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    // ننزل لحد رسالة الخطأ
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -520));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'auth_error_retry');
  }, timeout: const Timeout(Duration(seconds: 90)));
}
