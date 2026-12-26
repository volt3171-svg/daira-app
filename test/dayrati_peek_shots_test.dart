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
import 'package:app/screens/post_sheets.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': 'بذاكر باكوريا.',
    'school': 'مدرسة المحلة الثانوية',
    'city': 'الغربية',
    'points': 86,
    'photo': null,
    'verified_kind': '',
  };
  return s;
}

final feed = [
  {
    'id': 2,
    'body': 'خلصت مراجعة الأحياء أخيرًا. اللي عايز يلحق المراجعة يكتبلي.',
    'images': ['a.jpg'],
    'created_at': DateTime.now().subtract(const Duration(hours: 9)).toIso8601String(),
    'author': {'name': 'سارة علي', 'photo': null},
    'likes': 24,
    'comments': 3,
    'shares': 2,
    'liked': false,
  },
  {
    'id': 1,
    'body': 'بوست من عندي أنا.',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
    'author': {'name': 'عبدالرحمن', 'photo': null},
    'likes': 5,
    'comments': 0,
    'shares': 0,
    'liked': false,
  },
];

final comments = [
  {
    'id': 11,
    'body': 'ربنا يوفقك يا سارة، أنا جاي إن شاء الله.',
    'created_at': DateTime.now().subtract(const Duration(hours: 7)).toIso8601String(),
    'author': {'name': 'يوسف محمود', 'photo': null},
  },
  {
    'id': 12,
    'body': 'ممكن تلخيص للأجزاء الصعبة؟',
    'created_at': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
    'author': {'name': 'منة الله', 'photo': null},
  },
  {
    'id': 13,
    'body': 'تمام جدًا، المذاكرة الجماعية بتفرق فعلًا.',
    'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    'author': {'name': 'أحمد طارق', 'photo': null},
  },
];

Widget wrap(
  Widget child,
  AppState s, {
  Brightness brightness = Brightness.dark,
  Size size = const Size(411, 892),
  EdgeInsets viewInsets = EdgeInsets.zero,
}) =>
    ChangeNotifierProvider<AppState>.value(
      value: s,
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
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: const EdgeInsets.only(top: 28, bottom: 16),
            viewInsets: viewInsets,
          ),
          child: Scaffold(
            extendBody: true,
            backgroundColor: brightness == Brightness.dark
                ? const Color(0xFF0B0E13)
                : const Color(0xFFF2EDE2),
            body: child,
            bottomNavigationBar: GlassTabBar(items: appTabItems(s), index: 3, onSelect: (_) {}),
          ),
        ),
      ),
    );

void main() {
  testWidgets('daira peek sheets shots', (t) async {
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

    Future<void> pumpApp({
      Brightness brightness = Brightness.dark,
      Size size = const Size(411, 892),
      EdgeInsets viewInsets = EdgeInsets.zero,
    }) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 80));
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: wrap(
          DairaTab(debugFeed: feed),
          fakeState(),
          brightness: brightness,
          size: size,
          viewInsets: viewInsets,
        ),
      ));
      await t.pump(const Duration(milliseconds: 350));
      // نفس اللي بيحصل في التطبيق: البوست بيتحرّك لأول الشاشة قبل الشيت.
      final card = t.element(find.byType(PostCard).first);
      await Scrollable.ensureVisible(card, alignment: 0);
      await t.pump(const Duration(milliseconds: 200));
    }

    // غامق: البوست فوق والتعليقات تحته
    await pumpApp();
    final ctx = t.element(find.byType(DairaTab));
    showPostComments(ctx, postId: 2, debugComments: comments);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('peek_comments_dark');

    // تعليقات كتير: الشيت بيكبر لحد الحد الأقصى والباقي سكرول
    await pumpApp();
    final ctxMany = t.element(find.byType(DairaTab));
    showPostComments(ctxMany, postId: 2, debugComments: [
      ...comments,
      for (var i = 0; i < 9; i++)
        {
          'id': 100 + i,
          'body': 'تعليق رقم ${i + 4} على البوست ده.',
          'created_at': DateTime.now().subtract(Duration(hours: 1, minutes: i * 5)).toIso8601String(),
          'author': {'name': 'زميل ${i + 1}', 'photo': null},
        },
    ]);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('peek_comments_many');

    // فاتح
    await pumpApp(brightness: Brightness.light);
    final ctxL = t.element(find.byType(DairaTab));
    showPostComments(ctxL, postId: 2, debugComments: comments);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('peek_comments_light');

    // شاشة ٣٦٠px
    await pumpApp(size: const Size(360, 740));
    t.view.physicalSize = const Size(720, 1480);
    await t.pump(const Duration(milliseconds: 120));
    final ctx360 = t.element(find.byType(DairaTab));
    showPostComments(ctx360, postId: 2, debugComments: comments);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('peek_comments_360');
    t.view.physicalSize = const Size(822, 1784);
    await t.pump(const Duration(milliseconds: 120));

    // الكيبورد مفتوح: الشيت وحقل الكتابة فوقه
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await pumpApp();
    final ctxKb = t.element(find.byType(DairaTab));
    showPostComments(ctxKb, postId: 2, debugComments: comments);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot('peek_comments_keyboard');
    t.view.viewInsets = FakeViewPadding.zero;

    // شيت الشير تحت البوست — غامق وفاتح
    await pumpApp();
    await t.tap(find.byIcon(Icons.share_outlined).first);
    await t.pumpAndSettle();
    await shot('peek_share_dark');

    await pumpApp(brightness: Brightness.light);
    await t.tap(find.byIcon(Icons.share_outlined).first);
    await t.pumpAndSettle();
    await shot('peek_share_light');

    await pumpApp(size: const Size(360, 740));
    t.view.physicalSize = const Size(720, 1480);
    await t.pump(const Duration(milliseconds: 120));
    await t.tap(find.byIcon(Icons.share_outlined).first);
    await t.pumpAndSettle();
    await shot('peek_share_360');
    t.view.physicalSize = const Size(822, 1784);
  });
}
