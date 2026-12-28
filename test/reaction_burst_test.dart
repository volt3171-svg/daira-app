import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/daira_tab.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': 'بذاكر باكوريا.',
    'points': 86,
    'photo': null,
    'verified_kind': '',
  };
  return s;
}

final post = {
  'id': 2,
  'body': 'خلصت مراجعة الأحياء أخيرًا. اللي عايز يلحق المراجعة يكتبلي.',
  'images': <String>[],
  'created_at': DateTime.now().subtract(const Duration(hours: 9)).toIso8601String(),
  'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
  'likes': 24,
  'comments': 3,
  'shares': 2,
  'liked': false,
};

Future<void> boot(WidgetTester t) async {
  await loadPreviewFonts();
  t.view.physicalSize = const Size(1080, 1400);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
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
            body: SingleChildScrollView(
              child: PostCard(post: post, debugComments: const []),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> shot(WidgetTester t, String path) async {
  final b = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final bytes = await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  });
  File(path).writeAsBytesSync(bytes!);
}

void main() {
  testWidgets('أنيميشن الريأكشن', (t) async {
    await boot(t);
    await t.longPress(find.text('عجبني'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('❤️').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 160));
    await shot(t, '/downloads/v274-reaction-burst.png');
    await t.pump(const Duration(milliseconds: 700));
    await shot(t, '/downloads/v274-reaction-settled.png');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
