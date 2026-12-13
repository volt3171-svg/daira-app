// تلات أشكال لبروفايل الصديق على 360dp.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/friend_profile.dart';
import 'package:app/glass_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

final _u = {
  'id': 'preview-friend',
  'name': 'مريم أشرف',
  'username': 'mariam',
  'bio': 'بذاكر طب، وبحب الكيمياء والرسم. لو محتاج ملخص أي محاضرة كلمني.',
  'city': 'المحلة الكبرى',
  'school': 'ثانوية المحلة',
  'photo': null,
  'blocked': false,
  'friend_state': 'friends',
  'points': 1240,
  'plan': 'plus',
  'created_at': '2026-03-11T10:00:00Z',
};

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  var n = 0;
  for (final style in FriendProfileStyle.values) {
    n++;
    testWidgets('بروفايل الصديق شكل $n', (tester) async {
      await loadPreviewFonts();
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final st = AppState()
        ..me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo'}
        ..ready = true;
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
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: GlassBackground(
                child: FriendProfileView(u: _u, style: style, onMessage: () {}, onBlock: () {}, onReport: () {}),
              ),
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await _shoot(tester, '/tmp/fp-${style.name}.png');
    });
  }
}
