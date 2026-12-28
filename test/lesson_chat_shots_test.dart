import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/lesson_chat.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

final Map<String, dynamic> lesson = {
  'id': 7,
  'title': 'فيزياء',
  'explanation':
      'الاحتكاك قوة بتقاوم حركة الجسم على السطح، وبتتوقف على نوع السطح والضغط بينهم.',
  'ideas': [
    'الاحتكاك بيقاوم حركة الجسم',
    'بيزيد مع خشونة السطح',
    'بيتحوّل لطاقة حرارة',
  ],
  'questions': [
    {
      'id': 1,
      'q': 'إيه اللي بيقيس مقاومة الجسم لتغيير حالته؟',
      'options': ['الكتلة', 'السرعة', 'القوة'],
      'answer': 'الكتلة',
    },
    {
      'id': 2,
      'q': 'امتى بيزيد الاحتكاك بين جسمين؟',
      'options': ['الضغط يزيد', 'الحرارة تقل', 'السرعة تزيد'],
      'answer': 'الضغط يزيد',
    },
    {
      'id': 3,
      'q': 'اشرح في سطر إزاي الاحتكاك بيولّد حرارة؟',
      'options': <String>[],
      'answer': '',
    },
  ],
};

Future<void> boot(WidgetTester t) async {
  await loadPreviewFonts();
  t.view.physicalSize = const Size(1080, 2640);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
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
          initialRoute: '/lesson',
          routes: {
            '/': (_) => const Scaffold(backgroundColor: Color(0xFF131722)),
            '/lesson': (_) => Builder(
              builder: (c) => MediaQuery(
                data: MediaQuery.of(c).copyWith(padding: const EdgeInsets.only(top: 28)),
                child: LessonChatScreen(lesson: lesson),
              ),
            ),
          },
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> shot(WidgetTester t, String path) async {
  final b = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final bytes = await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  });
  File(path).writeAsBytesSync(bytes!);
}

void main() {
  testWidgets('كارت السؤال', (t) async {
    await boot(t);
    await shot(t, '/downloads/lesson-chat-2a.png');
  }, timeout: const Timeout(Duration(seconds: 40)));

  testWidgets('بعد الإجابة', (t) async {
    await boot(t);
    await t.tap(find.text('القوة'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.drag(find.byType(ListView).first, const Offset(0, 300));
    await t.pump(const Duration(milliseconds: 400));
    await shot(t, '/downloads/lesson-chat-2b.png');
  }, timeout: const Timeout(Duration(seconds: 40)));

  testWidgets('سؤال مفتوح', (t) async {
    await boot(t);
    await t.tap(find.text('القوة'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.ensureVisible(find.text('الضغط يزيد'));
    await t.pump();
    await t.tap(find.text('الضغط يزيد'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, '/downloads/lesson-chat-2c.png');
  }, timeout: const Timeout(Duration(seconds: 40)));
}
