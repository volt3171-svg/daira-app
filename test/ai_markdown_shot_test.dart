import 'package:flutter/material.dart';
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

const _reply = '''أه يا نجم، خلينا نعملك جدول مذاكرة الأسبوع كده:

**الأسبوع كله-**
- **الأحد**: 1.5 ساعة في اللغة العربية، 30 دقيقة للراحة.
- **الاثنين**: 2 ساعة في الكيمياء، 1 ساعة في اللغة الإنجليزية، 30 دقيقة للراحة.
- **الثلاثاء**: 1.5 ساعة في الجغرافيا، 1 ساعة في الاقتصاد، 30 دقيقة للتمارين.
- **الأربعاء**: 2 ساعة في مادة الفيزياء، 1 ساعة في الرياضيات، 30 دقيقة للراحة.
- **الخميس**: 1.5 ساعة في اللغة العربية، 1 ساعة في التاريخ، 30 دقيقة للتمارين.
- **الجمعة**: مراجعة شاملة: 2 ساعة في كل مادة.''';

void main() {
  testWidgets('رد المساعد: ماركداون وأرقام', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 900);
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
            {'id': 1, 'role': 'user', 'content': 'خطط لي مذاكرة الأسبوع', 'created_at': now},
            {'id': 2, 'role': 'assistant', 'content': _reply, 'created_at': now},
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('shots/ai_md.png'));
  });
}
