import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Widget header({required bool dark, required String kind}) {
  final bg = dark ? const Color(0xFF0E1218) : const Color(0xFFF6F7FB);
  final fg = dark ? Colors.white : const Color(0xFF10151E);
  final dim = dark ? Colors.white70 : const Color(0xFF6B7280);
  final card = dark ? const Color(0xFF1B2130) : Colors.white;
  final Widget badge = kind == 'crown'
      ? Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: const Color(0x33E3B872), borderRadius: BorderRadius.circular(99)),
          child: const Icon(Icons.workspace_premium_rounded, size: 17, color: Color(0xFFE3B872)))
      : Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: const Color(0x3337D8A0), borderRadius: BorderRadius.circular(99)),
          child: const Icon(Icons.verified_rounded, size: 17, color: Color(0xFF37D8A0)));
  Widget chip(String t, IconData ic) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(t, style: TextStyle(fontSize: 12.5, color: fg)),
          const SizedBox(width: 5), Icon(ic, size: 14, color: dim),
        ]));
  return Container(
    color: bg,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 96, height: 96,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: dark ? Colors.white : const Color(0xFFE5E7EB), width: 3)),
        child: const CircleAvatar(backgroundColor: Color(0xFF8A6E5A), child: Icon(Icons.person, size: 44, color: Colors.white70)),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('medo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
        const SizedBox(width: 6), badge,
      ]),
      const SizedBox(height: 2),
      Text('@abdulrahman', style: TextStyle(fontSize: 13.5, color: dim)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        chip('الثانوي اجهور', Icons.school_rounded), const SizedBox(width: 8), chip('اجهور الكبير', Icons.place_rounded),
      ]),
    ]),
  );
}

void main() {
  testWidgets('badge previews', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(780, 1300);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final k in ['crown', 'check']) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(MaterialApp(
          theme: harnessTheme(),
          home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(
            body: header(dark: dark, kind: k))),
        ));
        await tester.pumpAndSettle();
        await expectLater(find.byType(Scaffold),
            matchesGoldenFile('goldens/badge_${k}_${dark ? 'dark' : 'light'}.png'));
      }
    }
  });
}
