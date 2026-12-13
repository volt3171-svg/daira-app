// معاينة «الناس» بالبحث في الهيدر على 360dp: الحالة العادية وحالة البحث، عربي وإنجليزي.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/people.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<List<Map<String, dynamic>>> myFriends() async => [
        {'id': 'u1', 'name': 'مصطفى سيد', 'username': 'mostafa', 'photo': null, 'friend_state': 'friends'},
        {'id': 'u2', 'name': 'كريم فتحي', 'username': 'karim', 'photo': null, 'friend_state': 'friends'},
        {'id': 'u3', 'name': 'محمود عبد الرحمن', 'username': 'mahmoud', 'photo': null, 'friend_state': 'friends'},
      ];
  @override
  Future<List<Map<String, dynamic>>> friendRequests() async => [
        {'id': 'u4', 'name': 'أحمد مصطفى', 'username': 'ahmed', 'photo': null, 'request_id': 7},
      ];
  @override
  Future<List<Map<String, dynamic>>> searchPeople(String q) async => [
        {'id': 'u5', 'name': 'عبدالله أحمد', 'username': 'abdullah', 'photo': null, 'friend_state': 'none'},
        {'id': 'u6', 'name': 'عبد الرحمن سيد', 'username': 'abdo.sayed', 'photo': null, 'friend_state': 'pending_out'},
        {'id': 'u7', 'name': 'عبد العزيز حسن', 'username': 'abdulaziz', 'photo': null, 'friend_state': 'pending_in'},
        {'id': 'u8', 'name': 'عبد الستار فؤاد', 'username': 'abdelsattar', 'photo': null, 'friend_state': 'accepted'},
      ];
}

class _P extends AppState {
  final _f = _FakeApi();
  _P(String l) {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'uls', 'role': 'user', 'photo': null};
    lang = l;
    gLang = l;
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      File(path).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('people header $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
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
            home: Directionality(
              textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: const PeopleScreen(),
            ),
          ),
        ),
      ));
      await t.pump();
      for (var i = 0; i < 10; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/people-closed-$lang.png');

      await t.tap(find.byIcon(Icons.search_rounded));
      await t.pump();
      await t.enterText(find.byType(TextField), lang == 'ar' ? 'عبدالله' : 'abdullah');
      await t.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 10; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/people-search-$lang.png');
    });
  }
}
