import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/profile_home.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'ABDO AHMED',
    'username': 'just',
    'bio': 'fuonder',
    'school': 'اجهور الثانوي بنين',
    'city': 'اجهور الكبير',
    'points': 800,
    'photo': null,
    'verified_kind': 'owner',
  };
  return s;
}

final posts = [
  {
    'id': 21,
    'body': 'بوست من عندي أنا — ده اللي فيه تعديل ومسح.',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
    'author': {'id': 1, 'name': 'ABDO AHMED', 'photo': null},
    'likes': 5,
    'comments': 1,
    'shares': 0,
    'liked': false,
  },
  {
    'id': 22,
    'body': 'بوست تاني بالصور.',
    'images': ['a.jpg'],
    'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    'author': {'id': 1, 'name': 'ABDO AHMED', 'photo': null},
    'likes': 12,
    'comments': 3,
    'shares': 1,
    'liked': true,
  },
];

/// بوستات الزائر: لصاحب البروفايل نفسه — نفس اللي `user_posts` بيرجّعه (author_id = p_id).
final visitorPosts = [
  {
    'id': 21,
    'body': 'خلصت مراجعة الأحياء أخيرًا. اللي عايز يلحق المراجعة يكتبلي.',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
    'likes': 24,
    'comments': 3,
    'shares': 1,
    'liked': false,
  },
  {
    'id': 22,
    'body': 'مين معايا في مراجعة الفيزيا بكرة الصبح؟',
    'images': <String>[],
    'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
    'likes': 9,
    'comments': 0,
    'shares': 0,
    'liked': false,
  },
];

void main() {
  testWidgets('profile home shots', (t) async {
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

    Future<void> pump(Widget child, {Size size = const Size(411, 892)}) async {
      t.view.physicalSize = Size(size.width * 2, size.height * 2);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 60));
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
            home: child,
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 400));
    }

    // بروفايل الزائر: نفس شكل «حسابي» من غير جير/تعديل/مشاركة/دعوة
    await pump(ProfileHome(
      userId: '2',
      debugUser: {
        'id': 2,
        'name': 'سارة علي',
        'username': 'sara',
        'bio': 'بذاكر أحياء وبحب القراءة',
        'school': 'مدرسة المحلة الثانوية',
        'city': 'الغربية',
        'photo': null,
        'verified_kind': 'verified',
      },
      debugStats: {'points': 420, 'rating': 0, 'matches': 3, 'minutes': 45},
      debugPosts: visitorPosts,
    ));
    await shot('profile_visitor');

    // تاب «مذاكرة» عند الزائر
    await t.tap(find.text('مذاكرة').first);
    await t.pump(const Duration(milliseconds: 300));
    await shot('profile_visitor_study');

    // «حسابي» ببوستاتي الحقيقية
    await pump(ProfileHome(debugPosts: posts));
    await shot('profile_me_posts');

    // ٣٦٠px
    await pump(
      ProfileHome(
        userId: '2',
        debugUser: {
          'id': 2,
          'name': 'سارة علي',
          'username': 'sara',
          'bio': 'بذاكر أحياء',
          'school': 'مدرسة المحلة الثانوية',
          'city': 'الغربية',
          'photo': null,
          'verified_kind': 'verified',
        },
        debugStats: {'points': 420, 'matches': 3, 'minutes': 45},
        debugPosts: visitorPosts,
      ),
      size: const Size(360, 740),
    );
    await shot('profile_visitor_360');

    // «حسابي» على ٣٦٠px
    await pump(ProfileHome(debugPosts: posts), size: const Size(360, 740));
    await shot('profile_me_360');
  });
}
