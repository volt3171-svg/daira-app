import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/strings.dart';
import '_harness.dart';

Widget _dialog(String body, String title) => MaterialApp(
  theme: harnessTheme(),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Builder(builder: (c) => Scaffold(
      backgroundColor: const Color(0xFF0E1218),
      body: Center(child: AlertDialog(
        title: Text(title, textDirection: TextDirection.rtl),
        content: Text(body, textDirection: TextDirection.rtl),
        actions: [TextButton(onPressed: () {}, child: const Text('تمام'))],
      )),
    )),
  ),
);

void main() {
  testWidgets('ban dialog ar', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(780, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final body = 'حسابك واقف ١٢ ساعة · بسبب: شتيمة وتعدي في الشات. هيرجع يشتغل بعد 11 ساعة و40 دقيقة.\n\n'
        'لو شايف إن الحظر ده ظلم، اكتب في شات البلاغات وهنراجع البلاغ.';
    await tester.pumpWidget(_dialog(body, 'حسابك موقوف مؤقتًا'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/ban_dialog_205.png'));
  });
}
