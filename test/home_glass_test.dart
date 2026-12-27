import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/home.dart';
import 'package:app/glass_theme.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 95,
        'now': {
          'studying': 12,
          'playing': 4,
          'people': const [],
        },
        'next_match': {
          'pitch': 'ملعب النادي',
          'starts_at': DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
        },
        'next_event': {
          'title': 'ورشة تصوير',
          'starts_at': DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
        },
      };

  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => [
        {'title': 'تحدي مذاكرة الأسبوع', 'target_minutes': 300, 'my_minutes': 95, 'reward_points': 50},
      ];

  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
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

void main() {
  testWidgets('رندر الرئيسية', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: _PreviewState(),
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
    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shot('home_glass');

    // الوضع العادي: لازم يطلع زي الأول بالظبط
    gGlass.value = false;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot('home_normal');
  });
}
