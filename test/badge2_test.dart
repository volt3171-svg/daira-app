import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Widget head({required bool dark, required bool owner}) {
  final bg = dark ? const Color(0xFF0E1218) : const Color(0xFFF6F7FB);
  final fg = dark ? Colors.white : const Color(0xFF10151E);
  final col = owner ? const Color(0xFFE9A93B) : const Color(0xFF37D8A0);
  return Container(color: bg, padding: const EdgeInsets.symmetric(vertical: 26),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const CircleAvatar(radius: 40, backgroundColor: Color(0xFF8A6E5A), child: Icon(Icons.person, size: 40, color: Colors.white70)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('medo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
        const SizedBox(width: 6),
        Icon(Icons.verified, size: 19, color: col),
      ]),
      const SizedBox(height: 2),
      Text('@abdulrahman', textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 13.5, color: dark ? Colors.white60 : const Color(0xFF6B7280))),
    ]));
}

void main() {
  testWidgets('badge2', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(780, 700);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final owner in [true, false]) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(MaterialApp(theme: harnessTheme(),
          home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: head(dark: dark, owner: owner)))));
        await tester.pumpAndSettle();
        await expectLater(find.byType(Scaffold),
          matchesGoldenFile('goldens/b2_${owner ? 'owner' : 'verified'}_${dark ? 'dark' : 'light'}.png'));
      }
    }
  });
}
