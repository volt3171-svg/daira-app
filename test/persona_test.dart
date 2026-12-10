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
import 'package:app/screens/ai_persona.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<List<Map<String, dynamic>>> personaList() async => [
        {'key': 'masri', 'label': 'مصري طبيعي', 'body': 'أنت مساعد دراسي جوه تطبيق دايرة. اتكلم مصري بحت زي ما الناس بتكتب في الواتس، مش فصحى خالص.'},
        {'key': 'wa2eh', 'label': 'وقح', 'body': 'أنت مساعد دراسي جوه تطبيق دايرة، وطبعك وقح ولسانك سليط بطريقة مضحكة، زي صاحب مصري بيهزر.'},
        {'key': 'mo3allem', 'label': 'معلّم جد', 'body': 'أنت مساعد دراسي جوه تطبيق دايرة، ومعلّم منظم وحازم. اتكلم مصري بحت زي الواتس، مش فصحى خالص.'},
        {'key': 'moshagge3', 'label': 'مشجّع هادي', 'body': 'أنت مساعد دراسي جوه تطبيق دايرة، وطبعك هادي ومطمن. اتكلم مصري بحت زي الواتس، مش فصحى خالص.'},
      ];
  @override
  Future<Map<String, dynamic>> myPersona() async => {'preset': 'wa2eh', 'label': 'وقح', 'body': ''};
}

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
  testWidgets('شخصية المساعد بالاسم بس', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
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
          home: const AiPersonaScreen(),
        ),
      ),
    ));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/persona_names.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
