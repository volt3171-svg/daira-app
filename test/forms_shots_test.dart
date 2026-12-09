import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

Future<void> shot(WidgetTester tester, Widget home, String path) async {
  final app = AppState();
  try { app.setMe({'email': 'abdo444@gmail.com', 'name': 'عبدالرحمن'}); } catch (_) {}
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: app,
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
        home: home,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('change email and change password forms', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await shot(tester, const ChangeEmailScreen(), '/downloads/form_email.png');
    await shot(tester, const ChangePasswordScreen(), '/downloads/form_password.png');
  });
}
