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
    'bio': '',
    'points': 86,
    'photo': null,
    'verified_kind': 'owner',
  };
  return s;
}

Map<String, dynamic> post(int id, String body, String name) => {
      'id': id,
      'body': body,
      'images': <String>[],
      'created_at': DateTime.now().subtract(Duration(hours: id)).toIso8601String(),
      'author': {'id': id + 1, 'name': name, 'photo': null, 'verified_kind': ''},
      'likes': 3,
      'comments': 2,
      'shares': 0,
      'liked': false,
    };

void main() {
  testWidgets('feed comments with keyboard inside the real shell', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    final feed = [
      post(1, 'خلصت مراجعة الأحياء أخيرًا. اللي عايز يلحق المراجعة يكتبلي.', 'سارة علي'),
      post(2, 'مين معايا في مراجعة الفيزيا بكرة الصبح؟ أنا هبدأ من الفصل التالت.', 'يوسف محمود'),
      post(3, 'شكرًا لكل اللي ساعدني في المشروع، ربنا يكرمكم.', 'منة الله'),
    ];

    Widget shell({required bool keyboard}) => ChangeNotifierProvider<AppState>.value(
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
            builder: (ctx, child) => Stack(
              children: [
                Positioned.fill(child: child!),
                if (keyboard)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: fakeKeyboard(
                      height: t.view.viewInsets.bottom / t.view.devicePixelRatio,
                    ),
                  ),
              ],
            ),
            home: Builder(
              builder: (ctx) => Scaffold(
                extendBody: true,
                body: MediaQuery(
                  data: MediaQuery.of(ctx).copyWith(
                    padding: MediaQuery.of(ctx)
                        .padding
                        .copyWith(bottom: GlassTabBar.contentPad),
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: DairaTab(debugFeed: feed),
                ),
                bottomNavigationBar: floatingTabBar(ctx),
              ),
            ),
          ),
        );

    Future<void> pumpShell({bool keyboard = false}) async {
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: shell(keyboard: keyboard),
      ));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await pumpShell();
    await t.drag(find.byType(ListView).first, const Offset(0, -320));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('تعليق').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('kb_before');

    // الكيبورد بيفتح: ٣١٠dp
    t.view.viewInsets = const FakeViewPadding(bottom: 620);
    await t.pump();
    await t.showKeyboard(find.byType(TextField).first);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    // نعيد الرسم بالكيبورد المرسوم
    await pumpShell(keyboard: true);
    await t.showKeyboard(find.byType(TextField).first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('kb_after');
  });
}
