import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/ai.dart';
import 'package:app/widgets.dart';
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

// ---- option A: a quiet full-width bar ----
Widget barToast(String message, {required bool error}) {
  final accent = error ? kDanger : kSlateText;
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF16211D),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: accent.withValues(alpha: 0.35)),
    ),
    child: Row(children: [
      Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, size: 18, color: accent),
      const SizedBox(width: 10),
      Expanded(child: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFFE9F1EE)))),
    ]),
  );
}

// ---- option B: a compact pill ----
Widget pillToast(String message, {required bool error}) {
  final accent = error ? kDanger : kSlateText;
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF121A17),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: accent.withValues(alpha: 0.5)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 24, height: 24,
        decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
        child: Icon(error ? Icons.close_rounded : Icons.check_rounded, size: 15, color: accent),
      ),
      const SizedBox(width: 8),
      Flexible(child: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, height: 1.4, color: Color(0xFFE9F1EE)))),
      const SizedBox(width: 6),
    ]),
  );
}

Widget emptyState() {
  final hint = const Color(0xFF8AA39A);
  return Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(color: kPrimary.withValues(alpha: 0.10), shape: BoxShape.circle),
          child: const Icon(Icons.forum_outlined, size: 32, color: kPrimary),
        ),
        const SizedBox(height: 16),
        const Text('مفيش محادثات محفوظة لسه', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFFE9F1EE))),
        const SizedBox(height: 6),
        Text('أي محادثة تفتحها مع المساعد بتتحفظ هنا وتقدر ترجع لها',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.6, color: hint)),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.add_comment_outlined, size: 18),
          label: const Text('ابدأ محادثة'),
        ),
      ]),
    ),
  );
}

void main() {
  testWidgets('design previews', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    Widget canvas(String label, Widget Function(String, {required bool error}) toast) => Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            home: Scaffold(
              body: Stack(children: [
                Positioned.fill(child: ChangeNotifierProvider<AppState>.value(
                    value: AppState(),
                    child: AiLibraryScreen(loader: (_) async => <Map<String, dynamic>>[]))),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    toast('تم حذف المحادثة', error: false),
                    toast('مش قادر أحفظ التغيير، جرّب تاني', error: true),
                    const SizedBox(height: 28),
                  ]),
                ),
                Positioned(
                  top: 18, right: 20,
                  child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8AA39A))),
                ),
              ]),
            ),
          ),
        );

    await tester.pumpWidget(canvas('اختيار ١: شريط هادي بعرض الشاشة', (m, {required bool error}) => barToast(m, error: error)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/option_a.png'));

    await tester.pumpWidget(canvas('اختيار ٢: كبسولة صغيرة على الجنب', (m, {required bool error}) => pillToast(m, error: error)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/option_b.png'));
  });
}
