import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/google_button.dart';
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
  testWidgets('شكل شاشة التسجيل مع زرار جوجل', (tester) async {
    await loadPreviewFonts();
    // نفس عرض التليفون، وطوّل شوية عشان الفورم كله يبان في صورة واحدة
    tester.view.physicalSize = const Size(1170, 3900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    for (final slot in GoogleSlot.values) {
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: AppState(),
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
            home: AuthScreen(key: ValueKey(slot.name), googleSlot: slot),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text(T('have_invite_code')));
      await tester.pumpAndSettle();
      // نستنى صورة علامة جوجل تتحمّل قبل الصورة
      await tester.runAsync(() async {
        await precacheImage(const AssetImage('assets/google_g.png'), tester.element(find.byType(GoogleSignInButton)));
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await shot(tester, '/downloads/google_signup_${slot.name}.png');
    }
  });
}
