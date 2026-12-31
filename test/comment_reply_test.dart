import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/post_sheets.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {'id': 1, 'name': 'عبدالرحمن', 'username': 'abdoahmed', 'photo': null};
  return s;
}

Map<String, dynamic> c(int id, String name, String body,
        {int? parent, int likes = 0, bool liked = false}) =>
    {
      'id': id,
      'body': body,
      'created_at': DateTime.now()
          .subtract(Duration(hours: 3 + id))
          .toIso8601String(),
      'parent_id': parent,
      'likes': likes,
      'liked': liked,
      'author': {'id': id + 100, 'name': name, 'photo': null, 'verified_kind': ''},
    };

void main() {
  testWidgets('الردود بتظهر تحت التعليق الأصلي مش كتعليق جديد',
      (t) async {
    t.view.physicalSize = const Size(720, 2400);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    final comments = [
      c(1, 'يوسف محمود', 'أنا جاي إن شاء الله.'),
      c(2, 'سارة علي', 'تمام يا يوسف، مستنياك.', parent: 1),
      c(3, 'منة الله', 'ممكن تلخيص؟'),
    ];

    await t.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: fakeState(),
      child: MaterialApp(
        theme: harnessTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: PostCommentsBody(
            postId: 7,
            debugComments: comments,
            inline: false,
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));

    // الرد جوه نفس اللستة، وتحته بالظبط من التعليق الأصلي.
    expect(find.text('تمام يا يوسف، مستنياك.'), findsOneWidget);
    expect(find.text('ممكن تلخيص؟'), findsOneWidget);
    final parentY = t.getTopLeft(find.text('أنا جاي إن شاء الله.')).dy;
    final replyY = t.getTopLeft(find.text('تمام يا يوسف، مستنياك.')).dy;
    final otherY = t.getTopLeft(find.text('ممكن تلخيص؟')).dy;
    expect(replyY, greaterThan(parentY));
    expect(otherY, greaterThan(replyY));

    // زرار «رد» موجود تحت كل تعليق (٣ تعليقات + الرد = ٣ جذور ورد واحد).
    expect(find.byKey(const ValueKey('comment_reply_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('comment_reply_3')), findsOneWidget);
    expect(find.byKey(const ValueKey('comment_like_2')), findsOneWidget);

    // دوس «رد» على تعليق: شريط الرد بيظهر فوق مربع الكتابة.
    expect(find.text('بترد على منة الله'), findsNothing);
    await t.tap(find.byKey(const ValueKey('comment_reply_3')));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('بترد على منة الله'), findsOneWidget);

    // وقفل الشريط بالـ× بيرجّع المربع عادي.
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('بترد على منة الله'), findsNothing);

    // نقفل الشجرة بهدوء عشان مفيش أنيميشن يفضل شغال بعد الاختبار.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 300));
  });
}
