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
import 'package:app/ink_switch.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/profile.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:app/screens/create_group.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 95,
        'now': {'studying': 12, 'playing': 4, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => const [];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
  @override
  Future<int> notifUnread() async => 0;
  @override
  Future<List<Map<String, dynamic>>> myNotifications() async => const [];
  @override
  Future<Map<String, dynamic>> studyStats() async => {'today_minutes': 95, 'week_minutes': 420, 'streak_days': 5};
  @override
  Future<Map<String, dynamic>> studyRankWeek() async => {'rows': const [], 'me': null};
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {
      'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240,
      'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': '', 'email': 'abdo@example.com',
    };
    ready = true;
  }
  @override
  Api get api => _fake;
}

Widget _wrap(AppState st, Widget home, {Size size = const Size(392, 850)}) {
  return RepaintBoundary(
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
        home: AppBackground(child: home),
      ),
    ),
  );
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
  testWidgets('إطارات السويتش', (tester) async {
    await loadPreviewFonts();
    gGlass.value = true;
    tester.view.physicalSize = const Size(300, 120);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var value = false;
    late StateSetter setSt;
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: AppBackground(
          child: StatefulBuilder(builder: (c, set) {
            setSt = set;
            return Center(child: InkSwitch(value: value, onChanged: (v) => set(() => value = v)));
          }),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await _shot(tester, '/downloads/ink072_f0_off.png');

    setSt(() => value = true);
    var last = 0;
    for (final t in [60, 140, 260, 400, 640]) {
      await tester.pump(Duration(milliseconds: t - last));
      last = t;
      await _shot(tester, '/downloads/ink072_on_$t.png');
    }
    setSt(() => value = false);
    last = 0;
    for (final t in [120, 300, 460]) {
      await tester.pump(Duration(milliseconds: t - last));
      last = t;
      await _shot(tester, '/downloads/ink072_off_$t.png');
    }
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, '/downloads/ink072_off_rest.png');
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, '/downloads/ink072_off_rest2.png');
  });

  for (final e in <String, Widget>{
    'settings': SettingsV2(),
    'profile': const ProfileTab(),
    'creategroup': const CreateGroupScreen(),
  }.entries) {
    testWidgets('رندر ${e.key}', (tester) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final st = _PreviewState()..prefs = prefs;
      gGlass.value = true;
      tester.view.physicalSize = const Size(392, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(st, e.value));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _shot(tester, '/downloads/ink072_${e.key}.png');
    });
  }
}
