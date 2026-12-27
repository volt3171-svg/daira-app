// معاينة الإنجليزي على 360dp: الرئيسية (والشريط) وحسابي.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/screens/home.dart';
import 'package:app/screens/profile.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 150,
        'now': {'studying': 12, 'playing': 5, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => [
        {'title': 'Weekly study challenge', 'target_minutes': 600, 'my_minutes': 240, 'reward_points': 50},
      ];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => [
        {'id': 1, 'status': 'confirmed'},
        {'id': 2, 'status': 'confirmed'},
        {'id': 3, 'status': 'cancelled'},
      ];
  @override
  Future<int> notifUnread() async => 0;
}

class _P extends AppState {
  final _f = _FakeApi();
  _P() {
    me = {
      'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'points': 50000,
      'city': 'El Mahalla', 'school': 'Mahalla Secondary', 'bio': '',
    };
    lang = 'en';
    gLang = 'en';
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

Future<void> _render(WidgetTester tester, Widget screen, String path) async {
  await loadPreviewFonts();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final st = _P()..prefs = prefs;
  gGlass.value = true;
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: st,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Directionality(textDirection: TextDirection.ltr, child: GlassBackground(child: screen)),
      ),
    ),
  ));
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await _shoot(tester, path);
}

Future<void> _renderAr(WidgetTester tester, String path) async {
  await loadPreviewFonts();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final st = AppState()
    ..me = {
      'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'points': 50000,
      'city': 'المحلة الكبرى', 'school': 'ثانوية المحلة', 'bio': '',
    }
    ..prefs = prefs
    ..ready = true;
  st.lang = 'ar';
  gLang = 'ar';
  gGlass.value = true;
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: st,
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
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: GlassBackground(child: ProfileTab()),
        ),
      ),
    ),
  ));
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await _shoot(tester, path);
}

void main() {
  testWidgets('AR my account with tappable address', (t) async {
    await _renderAr(t, '/tmp/ar-account-addr.png');
  });
  testWidgets('EN home', (t) async {
    await _render(t, const HomeScreen(), '/tmp/en-home.png');
  });
  testWidgets('EN my account', (t) async {
    await _render(t, const ProfileTab(), '/tmp/en-account.png');
  });
}
