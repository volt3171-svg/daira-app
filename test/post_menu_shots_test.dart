import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/daira_tab.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {'id': 1, 'name': 'ABDO AHMED', 'username': 'just', 'photo': null, 'verified_kind': ''};
  return s;
}

final feed = [
  {
    'id': 7,
    'body': 'بوست من عندي أنا — ده اللي فيه تعديل ومسح.',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    'author': {'id': 1, 'name': 'ABDO AHMED', 'photo': null},
    'likes': 5,
    'comments': 1,
    'shares': 0,
    'liked': false,
  },
  {
    'id': 8,
    'body': 'بوست من حد تاني — مفيش فيه قائمة.',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String(),
    'author': {'id': 2, 'name': 'سارة علي', 'photo': null},
    'likes': 9,
    'comments': 0,
    'shares': 0,
    'liked': false,
  },
];

void main() {
  testWidgets('post menu shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(822, 1784);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    SignedImage.debugBuilder = (path, fit) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3B4B7A), Color(0xFF1B2233)],
            ),
          ),
        );

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pumpApp({Brightness brightness = Brightness.dark, Size size = const Size(411, 892)}) async {
      t.view.physicalSize = Size(size.width * 2, size.height * 2);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 60));
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: fakeState(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(brightness: brightness),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              backgroundColor: brightness == Brightness.dark ? const Color(0xFF0B0E13) : const Color(0xFFF2EDE2),
              body: DairaTab(debugFeed: feed),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 350));
    }

    // قائمة ⋯ مفتوحة على البوست بتاعي
    await pumpApp();
    await t.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await t.pumpAndSettle();
    await shot('post_menu_open');

    // شيت التعديل بالنص الحالي
    await t.tap(find.text('تعديل').last);
    await t.pumpAndSettle();
    await shot('post_edit_sheet');

    // نفس القائمة في الفاتح وعلى ٣٦٠px
    await pumpApp(brightness: Brightness.light);
    await t.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await t.pumpAndSettle();
    await shot('post_menu_light');

    await pumpApp(size: const Size(360, 740));
    await t.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await t.pumpAndSettle();
    await shot('post_menu_360');
    t.view.physicalSize = const Size(822, 1784);

    // تأكيد المسح
    await pumpApp();
    await t.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await t.pumpAndSettle();
    await t.tap(find.text('احذف').last);
    await t.pumpAndSettle();
    await shot('post_delete_confirm');
  });
}
