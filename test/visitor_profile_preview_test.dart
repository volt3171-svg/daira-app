// معاينة بروفايل الزائر بالعربي والإنجليزي.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/friend_profile.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import '_harness.dart';

class _FakeApi extends Api {}

class _P extends AppState {
  final _f = _FakeApi();
  _P(String lang) {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'points': 50000};
    this.lang = lang;
    gLang = lang;
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

Future<void> _render(WidgetTester tester, String lang, String path) async {
  await loadPreviewFonts();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final st = _P(lang)..prefs = prefs;
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final u = {
    'id': 'x', 'name': lang == 'ar' ? 'عبدو أحمد' : 'ABDO AHMED', 'username': 'abdo',
    'city': lang == 'ar' ? 'المحلة الكبرى' : 'El Mahalla', 'school': lang == 'ar' ? 'ثانوية عامة' : 'Mahalla Secondary',
    'bio': '', 'photo': null, 'verified_kind': 'verified', 'blocked': false,
    'points': 1240, 'friends_count': 8, 'created_at': '2026-11-21T10:00:00Z',
  };
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: st,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: FriendProfileView(u: u, style: FriendProfileStyle.visitor,
            onMessage: () {}, onBlock: () {}, onReport: () {}, onShare: () {}),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 700));
  await _shoot(tester, path);
}

void main() {
  testWidgets('visitor ar', (t) async => _render(t, 'ar', '/tmp/visitor_ar.png'));
  testWidgets('visitor en', (t) async => _render(t, 'en', '/tmp/visitor_en.png'));
}
