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
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 0,
        'now': {'studying': 0, 'playing': 0, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => [
        {'title': 'تحدي مذاكرة الأسبوع', 'target_minutes': 600, 'my_minutes': 240, 'reward_points': 50},
      ];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
  @override
  Future<int> notifUnread() async => 0;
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


Future<void> _shot(WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('شريط التنقل: رئيسية ومذاكرة وحسابي', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = _PreviewState()..prefs = prefs;
    gGlass.value = true;
    gTab.value = 0;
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
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shot(tester, '/downloads/navfix_home.png');

    for (final entry in {2: 'study', 4: 'profile'}.entries) {
      gTab.value = entry.key;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final lists = find.byType(Scrollable);
      if (lists.evaluate().isNotEmpty) {
        await tester.drag(lists.last, const Offset(0, -1400));
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await _shot(tester, '/downloads/navfix_${entry.value}.png');
    }
  });
}
