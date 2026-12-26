import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/daira_tab.dart';
import 'package:app/screens/profile_home.dart';
import '_harness.dart' show harnessTheme;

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

Map<String, dynamic> postBy(int id, String name) => {
      'id': 10 + id,
      'body': 'بوست للتجربة',
      'images': <String>[],
      'created_at': DateTime.now().toIso8601String(),
      'author': {'id': id, 'name': name, 'photo': null, 'verified_kind': ''},
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'liked': false,
    };

Future<void> pumpCard(WidgetTester t, Map<String, dynamic> post) async {
  await t.pumpWidget(ChangeNotifierProvider<AppState>.value(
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
      home: Scaffold(
        body: ListView(padding: const EdgeInsets.all(12), children: [
          PostCard(post: post),
        ]),
      ),
    ),
  ));
  await t.pump(const Duration(milliseconds: 200));
}

void main() {
  setUp(() => gTab.value = 0);
  tearDown(() => gTab.value = 0);

  testWidgets('اسم صاحب البوست التاني يفتح بروفايل الزائر', (t) async {
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await pumpCard(t, postBy(2, 'سارة علي'));
    await t.tap(find.text('سارة علي'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProfileHome), findsOneWidget);
    expect(gTab.value, 0);
  });

  testWidgets('اسمك إنت يروح تاب «حسابي»', (t) async {
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await pumpCard(t, postBy(1, 'عبدالرحمن'));
    await t.tap(find.text('عبدالرحمن'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(ProfileHome), findsNothing);
    expect(gTab.value, 4);
  });

  testWidgets('اسم المعلّق يفتح بروفايله من جوه التعليقات', (t) async {
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(ChangeNotifierProvider<AppState>.value(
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
        home: Scaffold(
          body: ListView(padding: const EdgeInsets.all(12), children: [
            PostCard(
              post: postBy(2, 'سارة علي'),
              debugComments: [
                {
                  'id': 5,
                  'body': 'تمام جدًا',
                  'created_at': DateTime.now().toIso8601String(),
                  'author': {
                    'id': 3,
                    'name': 'يوسف محمود',
                    'photo': null,
                    'verified_kind': 'owner',
                  },
                },
              ],
            ),
          ]),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('تعليق').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.text('يوسف محمود'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProfileHome), findsOneWidget);
  });
}
