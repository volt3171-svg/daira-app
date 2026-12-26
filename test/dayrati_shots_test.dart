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
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': 'بذاكر باكوريا. ويحب الرياضة والقراءة.',
    'school': 'مدرسة المحلة الثانوية',
    'city': 'الغربية',
    'points': 86,
    'photo': null,
    'verified_kind': '',
  };
  return s;
}

Widget app(Widget child, AppState s) => ChangeNotifierProvider<AppState>.value(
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
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(411, 892),
            padding: EdgeInsets.only(top: 28, bottom: 16),
          ),
          child: child,
        ),
      ),
    );

final feed = [
  {
    'id': 3,
    'body': 'مذاكرة الفيزياء النهاردة في مكتبة المدينة — حد يحب ينضم؟',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
    'author': {'name': 'يوسف محمود', 'photo': null},
    'likes': 12,
    'comments': 3,
    'shares': 1,
    'liked': true,
  },
  {
    'id': 2,
    'body': 'خلصت مراجعة الأحياء أخيرًا. أخيرًا بريح بالي.',
    'images': ['a.jpg', 'b.jpg'],
    'created_at': DateTime.now().subtract(const Duration(hours: 9)).toIso8601String(),
    'author': {'name': 'سارة علي', 'photo': null},
    'likes': 24,
    'comments': 7,
    'shares': 2,
    'liked': false,
  },
  {
    'id': 1,
    'body': 'بوست من عندي أنا.',
    'images': ['c.jpg'],
    'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
    'author': {'name': 'عبدالرحمن', 'photo': null},
    'likes': 5,
    'comments': 0,
    'shares': 0,
    'liked': false,
  },
];

void main() {
  testWidgets('daira feed shots', (t) async {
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

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: app(DairaTab(debugFeed: feed), fakeState()),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await shot('daira_feed');

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: app(const DairaTab(debugFeed: []), fakeState()),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await shot('daira_empty');

    // شيت كتابة بوست
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: app(const DairaTab(debugFeed: []), fakeState()),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byTooltip('بوست جديد'));
    await t.pumpAndSettle();
    await shot('daira_compose');

    // شيت الشير من البوست
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: app(DairaTab(debugFeed: feed), fakeState()),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(Icons.share_outlined).first);
    await t.pumpAndSettle();
    await shot('daira_share');

    // شيت التعليقات
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: app(DairaTab(debugFeed: feed), fakeState()),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(Icons.chat_bubble_outline_rounded).first);
    await t.pumpAndSettle();
    await shot('daira_comments');
  });
}
