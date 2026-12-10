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
import 'package:app/screens/ai.dart';
import '_harness.dart';

class _FakeApi extends Api {}

class _S extends AppState {
  final _f = _FakeApi();
  _S() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240};
    ready = true;
  }
  @override
  Api get api => _f;
}

void main() {
  testWidgets('زر النسخ تحت رد المساعد', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now().toIso8601String();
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
          home: AiScreen(previewMessages: [
            {'id': 1, 'role': 'user', 'content': 'عايز أذاكر الفيزياء بكرة، أبدأ منين؟', 'created_at': now},
            {'id': 2, 'role': 'assistant', 'content': 'ابدأ بالقوانين الأساسية في أول الفصل، وبعدها حل مسألتين على كل قانون. لو حابب أعملك خطة على ٣ أيام قولهالي.', 'created_at': now},
            {'id': 3, 'role': 'user', 'content': 'تمام، اعملي خطة ٣ أيام', 'created_at': now},
            {'id': 4, 'role': 'assistant', 'content': 'يوم ١: القوانين و٤ مسائل. يوم ٢: أسئلة الامتحانات. يوم ٣: مراجعة سريعة وملخص.', 'created_at': now},
          ]),
        ),
      ),
    ));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/ai_copy.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
