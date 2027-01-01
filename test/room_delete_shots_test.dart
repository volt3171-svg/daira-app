import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/study_rooms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '_harness.dart';

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  testWidgets('شكل حذف الغرفة', (t) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = AppState()
      ..me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo'}
      ..prefs = prefs
      ..ready = true;
    s.appearance = 2;
    s.setGlass(true);
    t.view.physicalSize = const Size(1080, 2191);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final room = {
      'id': 7,
      'name': 'غرفة تيست',
      'subject': 'فيزياء',
      'owner_id': 'me',
      'owner': true,
      'active': true,
      'visibility': 'public',
      'invite_code': 'DAIRA-7',
      'goal_minutes': 600,
      'focus_started_at': DateTime.now().toUtc().subtract(const Duration(minutes: 12)).toIso8601String(),
      'focus_secs': 720,
      'count': 3,
      'studying': 2,
      'secs': 5400,
      'members': [
        {'id': 'me', 'name': 'ABDO', 'focusing': true, 'secs': 3600},
        {'id': 'u2', 'name': 'medo', 'focusing': true, 'secs': 1200},
        {'id': 'u3', 'name': 'goo', 'focusing': false, 'secs': 600},
      ],
      'notes': [
        {'body': 'خلصنا الفصل الأول', 'author': 'medo'},
      ],
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: s,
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
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudyRoomScreen(roomId: 7, initial: room),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await shoot(t, 'room_delete_bar');

    // دوس زرار الحذف → ديالوج التأكيد بنفس ستايل التطبيق
    await t.tap(find.byTooltip('امسح الغرفة'));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'room_delete_dialog');
  }, timeout: const Timeout(Duration(seconds: 120)));
}
