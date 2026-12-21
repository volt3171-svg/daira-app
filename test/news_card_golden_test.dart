import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/strings.dart';
import '_harness.dart';

void main() {
  testWidgets('news card publisher name', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(780, 520);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final post = {
      'title': 'تحديث رمضان 2027',
      'body': 'اشكال جديدة محتوي جديد نتمني ان ينال اعجابكم رمضان كريم',
      'created_at': '2026-12-20T20:26:41Z',
    };
    await tester.pumpWidget(MaterialApp(
      theme: harnessTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF141821), borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF37D8A0).withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.campaign_rounded, color: Color(0xFF37D8A0), size: 20)),
                  const SizedBox(width: 10),
                  const Text('', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(T('app'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const Spacer(),
                  const Text('20/12/2026 10:26 م', style: TextStyle(fontSize: 12, color: Colors.white54)),
                ]),
                const SizedBox(height: 12),
                Text(post['title']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(post['body']!, style: const TextStyle(fontSize: 15, height: 1.5)),
              ]),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/news_card_204.png'));
  });
}
