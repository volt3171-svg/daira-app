import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/chat_reasoning.dart';
import 'package:app/widgets.dart';

const _long =
    'السؤال بيطلب حل معادلة من الدرجة التانية، فالأول أكتب المعادلة في الصورة القياسية، '
    'وبعدين أحسب المميز ب² - ٤أج، وأشوف إشارته عشان أعرف عدد الحلول الحقيقية. '
    'بعد كده أطبّق القانون العام وأبسّط الجذور.';

Future<void> _fonts() async {
  for (final e in {
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf'],
    'Changa': ['assets/fonts/Changa-Regular.ttf', 'assets/fonts/Changa-Bold.ttf'],
  }.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
      }
    }
    await l.load();
  }
  final icons = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await l.load();
  }
}

void main() {
  testWidgets('reasoning block', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(420, 300));
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.dark, step: 2),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatReasoning(text: _long, started: DateTime.now().subtract(const Duration(seconds: 12)), live: true),
              const SizedBox(height: 10),
              ChatReasoning(text: _long, ms: 12400),
              const SizedBox(height: 10),
              ChatReasoning(text: _long, ms: 12400, cut: true),
            ],
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    // افتح التالت عشان يبان النص الكامل
    await tester.tap(find.byType(ChatReasoning).at(2));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/reasoning.png'));
  });
}
