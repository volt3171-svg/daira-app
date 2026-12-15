import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/rules_consent.dart';
import 'package:app/screens/auth.dart';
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
  testWidgets('شكل كارت القواعد في شاشة التسجيل', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    for (final b in [Brightness.dark, Brightness.light]) {
      final name = b == Brightness.dark ? 'dark' : 'light';
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: AppState(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(brightness: b),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: AuthScreen(key: ValueKey(name)),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // زرار «معايا كود دعوة» بينقل لشاشة التسجيل
      await tester.tap(find.text(T('have_invite_code')));
      await tester.pumpAndSettle();
      expect(find.byType(RulesConsentCard), findsOneWidget);

      // ننزل لآخر الشاشة عشان الكارت والزرار يبانوا كاملين
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -420));
      await tester.pumpAndSettle();

      await shot(tester, '/downloads/rules_card_${name}_off.png');
      await tester.tap(find.byType(RulesConsentCard));
      await tester.pumpAndSettle();
      await shot(tester, '/downloads/rules_card_${name}_on.png');
    }
  });
}
