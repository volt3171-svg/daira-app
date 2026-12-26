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
    'body': 'ربنا يوفقك يا سارة، أنا جاي إن شاء الله.',
    'created_at': DateTime.now().subtract(const Duration(hours: 7)).toIso8601String(),
    'author': {'id': 3, 'name': 'يوسف محمود', 'photo': null, 'verified_kind': 'owner'},
  },
  {
    'id': 12,
    'body': 'ممكن تلخيص للأجزاء الصعبة؟',
    'created_at': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
    'author': {'id': 4, 'name': 'منة الله', 'photo': null},
  },
  {
    'id': 13,
    'body': 'تمام جدًا، المذاكرة الجماعية بتفرق فعلًا.',
    'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    'author': {'id': 5, 'name': 'أحمد طارق', 'photo': null},
  },
];

void main() {
  testWidgets('post card shots', (t) async {
    await loadPreviewFonts();
    await loadEmojiFont();
    t.view.physicalSize = const Size(720, 1480);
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

    Future<void> pump({Brightness brightness = Brightness.dark}) async {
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
              backgroundColor: brightness == Brightness.dark
                  ? const Color(0xFF0B0E13)
                  : const Color(0xFFF2EDE2),
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  PostCard(post: post, debugComments: comments),
                  const SizedBox(height: 12),
                  PostCard(
                    post: {
                      ...post,
                      'id': 3,
                      'body': 'بوست تاني من غير تعليقات مفتوحة.',
                      'comments': 0,
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
    }

    // الكارت مقفول: شريط الريأكشنز + صف الأكشنز
    await pump();
    await shot('card_actions_dark');

    // الكارت والتعليقات مفتوحة جواه
    await t.tap(find.text('تعليق').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('card_comments_inline');

    // قائمة الريأكشنز: ٣ ستايلات مرقّمة
    for (final st in [1, 2, 3]) {
      await pump();
      reactionPickerStyle = st;
      await t.longPress(find.text('عجبني').first);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 80));
      }
      await shot('reactions_style$st');
      await t.tapAt(const Offset(6, 6));
      await t.pump(const Duration(milliseconds: 120));
    }
    reactionPickerStyle = 1;

    await pump(brightness: Brightness.light);
    await shot('card_actions_light');
    await t.tap(find.text('تعليق').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('card_comments_inline_light');
  });
}
