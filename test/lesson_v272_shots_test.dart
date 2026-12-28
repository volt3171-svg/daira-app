import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/lesson.dart';
import 'package:app/screens/lesson_chat.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

final Map<String, dynamic> lesson = {
  'id': 7,
  'title': 'العلم بين القانون والضمير',
  'explanation': 'الشرح',
  'ideas': ['فكرة'],
  'sections': [
    {
      'heading': 'قوة غير مسبوقة ووجهان للقوة',
      'body':
          'العلم على مر التاريخ قوة كبيرة بدأت باكتشاف النار وصنع الأدوات ووصلت لتقنيات ذكية وعلاج أمراض مستعصية. القوة دي ليها وشين: وش يخدم البشرية، ووش خطر لو اتقلبت لسلاح مدمر.',
      'example': 'النووي في توليد الكهرباء مقابل تحوله لسلاح.',
      'must_keep': ['قيمة العلم تتحدد بخضوعه للضمير'],
      'mistakes': ['العلم شر في ذاته — الصح إنه أداة'],
      'questions': [
        {
          'q': 'ما هو الوجه الآخر للقوة العلمية؟',
          'options': ['تسهيل التعليم', 'التداخل في طبيعة الإنسان', 'طاقة نظيفة'],
          'answer': 'التداخل في طبيعة الإنسان',
        },
      ],
    },
  ],
  'questions': [
    {
      'id': 1,
      'q': 'اشرح في سطر إزاي الضمير بيكمل القانون؟',
      'options': <String>[],
      'answer': '',
    },
  ],
};

Future<void> boot(WidgetTester t, Widget home) async {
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
          home: Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 28),
              ),
              child: home,
            ),
          ),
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
  testWidgets('درس جديد', (t) async {
    await boot(t, const LessonScreen());
    await shot(t, '/downloads/v272-new-lesson.png');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('مكتبتي', (t) async {
    await boot(t, const LessonScreen());
    await t.tap(find.byIcon(Icons.menu_book_rounded));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, '/downloads/v272-library.png');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('شرح تفصيلي + كومبوزر', (t) async {
    await boot(t, LessonChatScreen(lesson: lesson));
    await t.pump(const Duration(milliseconds: 400));
    await shot(t, '/downloads/v272-lesson-chat.png');
  }, timeout: const Timeout(Duration(seconds: 60)));

}
