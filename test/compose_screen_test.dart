import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/post_sheets.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': '',
    'points': 86,
    'photo': null,
    'verified_kind': 'owner',
  };
  return s;
}

void main() {
  testWidgets('compose screen shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: fakeState(),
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
          home: const ComposePostScreen(),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shot('compose_screen');

    // الكيبورد مفتوح: الزرار لازم يفضل ظاهر فوقه
    t.view.viewInsets = const FakeViewPadding(bottom: 620);
    await t.pump();
    await t.showKeyboard(find.byType(TextField).first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('compose_screen_keyboard');
  });
}
