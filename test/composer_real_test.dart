import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/ai.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('composer + bubbles, real screen', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    String iso(DateTime d) => d.toUtc().toIso8601String();

    final rows = <Map<String, dynamic>>[
      {'id': 1, 'role': 'user', 'content': 'ازيك، عايز أراجع التفاضل', 'created_at': iso(now.subtract(const Duration(minutes: 14)))},
      {'id': 2, 'role': 'user', 'content': 'ومعايا الدرس ده', 'file_name': 'درس-التفاضل.pdf', 'created_at': iso(now.subtract(const Duration(minutes: 13)))},
      {'id': 3, 'role': 'assistant', 'content': 'أهلاً بيك. خدت بالك من الدرس، تحب نبدأ بالقواعد ولا بتمارين؟', 'created_at': iso(now.subtract(const Duration(minutes: 12)))},
      {'id': 4, 'role': 'assistant', 'content': 'مشتقة 3س² هي 6س: نضرب الأس في المعامل وننقص الأس واحد.', 'created_at': iso(now.subtract(const Duration(minutes: 11)))},
      {'id': 5, 'role': 'user', 'content': 'تمام، و4س³؟', 'created_at': iso(now.subtract(const Duration(minutes: 2)))},
    ];

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: AiScreen(
            previewMessages: rows,
            previewStatus: {'remaining': 1998, 'limit': 2000},
            previewPersona: 'أسلوب معلم',
            previewPending: const [
              {'kind': 'pdf', 'name': 'درس-التفاضل.pdf', 'data': 'AA=='},
              {'kind': 'image', 'name': 'صورة المسألة', 'data': 'AA=='},
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/composer_real.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
