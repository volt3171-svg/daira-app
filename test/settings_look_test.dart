import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/settings_v2.dart';
import '_harness.dart';

Widget _app(double w, double h) {
  final s = AppState();
  s.me = {'id': 'me', 'name': 'عبده', 'email': 'abdoahmed.vex@gmail.com'};
  gGlass.value = true;
  final material = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: harnessTheme(),
    home: SettingsV2(),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
  );
  return ChangeNotifierProvider<AppState>.value(
    value: s,
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(size: Size(w, h)),
        child: SizedBox(width: w, height: h, child: material),
      ),
    ),
  );
}

Future<void> _shot(WidgetTester tester, String path, double w, double h) async {
  await tester.binding.setSurfaceSize(Size(w, h));
  await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: _app(w, h)));
  await tester.pump(const Duration(milliseconds: 300));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  final im = await b.toImage(pixelRatio: 2.0);
  final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('settings look row', (tester) async {
    await loadPreviewFonts();
    await _shot(tester, '/downloads/settings_look.png', 360, 760);
    expect(find.text('زجاج'), findsOneWidget);
  });
}
