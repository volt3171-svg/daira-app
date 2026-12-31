import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/strings.dart' show gLang;
import 'package:app/widgets.dart';
import 'package:app/screens/daira_tab.dart';
import '_harness.dart';

AppState fakeState({String lang = 'ar'}) {
  final s = AppState();
  s.lang = lang;
  gLang = lang;
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': 'بذاكر باكوريا.',
    'points': 86,
    'photo': null,
    'verified_kind': '',
  };
  return s;
}

final post = {
  'id': 2,
  'body': 'خلصت مراجعة الأحياء أخيرًا. اللي عايز يلحق المراجعة يكتبلي.',
  'images': <String>[],
  'created_at': DateTime.now().subtract(const Duration(hours: 9)).toIso8601String(),
  'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
  'likes': 24,
  'comments': 3,
  'shares': 2,
  'liked': false,
};

final comments = [
  {
    'id': 11,
    'body': 'أنا جاي إن شاء الله، هجيب معايا الملخص.',
    'created_at': DateTime.now().subtract(const Duration(hours: 7)).toIso8601String(),
    'parent_id': null,
    'likes': 4,
    'liked': false,
    'author': {'id': 3, 'name': 'يوسف محمود', 'photo': null, 'verified_kind': 'owner'},
  },
  {
    'id': 12,
    'body': 'تمام يا يوسف، مستنياك.',
    'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String(),
    'parent_id': 11,
    'likes': 1,
    'liked': true,
    'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
  },
];

void main() {
  testWidgets('comment reply and like shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(720, 3200);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pump({Brightness brightness = Brightness.dark, String lang = 'ar'}) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 60));
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: fakeState(lang: lang),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(brightness: brightness),
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              backgroundColor: brightness == Brightness.dark
                  ? const Color(0xFF0B0E13)
                  : const Color(0xFFF2EDE2),
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  PostCard(post: post, debugComments: comments),
                ],
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> openCommentsEn() async {
      await t.tap(find.text('Comment').first);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openComments() async {
      await t.tap(find.text('تعليق').first);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await pump();
    await openComments();
    await shot('comment_reply_dark');

    await pump(brightness: Brightness.light);
    await openComments();
    await shot('comment_reply_light');

    // إنجليزي: نفس الشكل من الشمال لليمين
    await pump(lang: 'en');
    await openCommentsEn();
    await shot('comment_reply_en');

    // حالة الرد: الشريط اللي فوق مربع الكتابة
    await pump();
    await openComments();
    await t.tap(find.byKey(const ValueKey('comment_reply_11')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('comment_reply_composer_dark');
  });
}
