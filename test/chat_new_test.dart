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
  testWidgets('new chat button opens a fresh conversation', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final rows = <Map<String, dynamic>>[
      {'id': 1, 'role': 'user', 'content': 'ازيك، عايز أراجع التفاضل', 'created_at': now.toUtc().toIso8601String()},
      {'id': 2, 'role': 'assistant', 'content': 'أهلاً بيك. تحب نبدأ بالقواعد؟', 'created_at': now.toUtc().toIso8601String()},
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
          home: AiScreen(previewMessages: rows, previewStatus: {'remaining': 1998, 'limit': 2000}, previewPersona: 'أسلوب معلم'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('التفاضل'), findsWidgets);

    await tester.tap(find.byIcon(Icons.edit_square));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('التفاضل'), findsNothing);

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chat_new.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
