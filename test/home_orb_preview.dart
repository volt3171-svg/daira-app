// معاينة الرئيسية على 360dp للتأكد إن زر المساعد العايم على الشمال.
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
import 'package:app/glass_theme.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 42,
        'now': {'studying': 12, 'playing': 5, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => [
        {'title': 'تحدي مذاكرة الأسبوع', 'target_minutes': 600, 'my_minutes': 240, 'reward_points': 50},
      ];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
  @override
  Future<int> notifUnread() async => 2;
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': ''};
    ready = true;
  }
  @override
  Api get api => _fake;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  testWidgets('الرئيسية ٣٦٠ والزر على الشمال', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = _PreviewState()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: state,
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
          home: const HomeScreen(),
        ),
      ),
    ));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shoot(tester, '/tmp/orb-home-top.png');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shoot(tester, '/tmp/orb-home-bottom.png');
  });
}
