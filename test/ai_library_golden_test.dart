import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/ai.dart';
import '_harness.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Noto Sans Arabic': ['assets/fonts/NotoSansArabic-Regular.ttf', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    'Noto Sans': ['assets/fonts/NotoSans-Regular.ttf', 'assets/fonts/NotoSans-Bold.ttf', 'assets/fonts/NotoSansArabic-Regular.ttf', 'assets/fonts/NotoSansArabic-Bold.ttf'],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final f in entry.value) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(Future.value(ByteData.sublistView(File(
      '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

void main() {
  testWidgets('ai library list and empty state', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final rows = <Map<String, dynamic>>[
      {'id': 1, 'title': 'شرح درس الحركة في العلوم', 'updated_at': '2026-12-08T20:10:00'},
      {'id': 2, 'title': 'مسألة رياضيات: تمرين 6 صفحة 42', 'updated_at': '2026-12-07T18:02:00'},
      {'id': 3, 'title': 'أسئلة مراجعة اللغة العربية', 'updated_at': '2026-12-06T09:45:00'},
    ];

    Widget wrap(Widget child) => ChangeNotifierProvider<AppState>.value(
          value: AppState(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            home: child,
          ),
        );

    await tester.pumpWidget(wrap(AiLibraryScreen(loader: (_) async => rows)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ai_library_list.png'));

    await tester.pumpWidget(wrap(KeyedSubtree(key: const ValueKey('empty'), child: AiLibraryScreen(loader: (_) async => <Map<String, dynamic>>[]))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ai_library_empty.png'));
  });
}
