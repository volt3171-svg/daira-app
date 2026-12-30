import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/ai.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '_harness.dart';

void main() {
  testWidgets('فيديو مؤشر الانتظار في شات مساعد دايرا', (t) async {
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

    final dir = Directory('/downloads/frames_ai');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);

    final now = DateTime.now().toIso8601String();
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
          home: AiScreen(
            previewStatus: {'remaining': 1998, 'limit': 2000},
            previewBusy: true,
            previewMessages: [
              {'id': 1, 'role': 'user', 'content': 'عايز ألخص درس الفيزياء قبل بكرة', 'created_at': now},
              {'id': 2, 'role': 'assistant', 'content': 'تمام، هبدأ معاك من أهم النقط. عندك كام ساعة؟', 'created_at': now},
              {'id': 3, 'role': 'user', 'content': 'ساعتين كده', 'created_at': now},
            ],
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));

    const fps = 24;
    const seconds = 8;
    final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    for (var i = 0; i < fps * seconds; i++) {
      await t.pump(const Duration(milliseconds: 1000 ~/ fps));
      await t.runAsync(() async {
        final img = await box.toImage(pixelRatio: 1080 / box.size.width);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/f_${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
      });
    }
  }, timeout: const Timeout(Duration(seconds: 600)));
}
