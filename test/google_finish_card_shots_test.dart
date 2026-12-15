import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/auth.dart';
import 'package:app/google_finish_card.dart';
import 'package:app/strings.dart';
import '_harness.dart';

Future<void> shot(WidgetTester tester, String path) async {
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('شاشة كمّل حسابك بعد الرجوع من جوجل', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    for (final dark in [true, false]) {
      final st = AppState();
      st.googlePending = true;
      st.googleInvite = 'DAIRA44B51';
      st.googleName = '';
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: st,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(brightness: dark ? Brightness.dark : Brightness.light),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const AuthScreen(),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(GoogleFinishCard), findsOneWidget);
      expect(tester.takeException(), isNull);
      await shot(tester, '/downloads/google_finish_${dark ? 'dark' : 'light'}.png');
    }
  });
}
