import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

Widget _row(String t) => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.10)))),
      child: Row(children: [
        Container(width: 40, height: 40, decoration: const BoxDecoration(color: Color(0xFF1FA37B), shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(t, style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.85)))),
      ]),
    );

void main() {
  testWidgets('iso', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    final body = Stack(children: [
      Positioned.fill(child: ClipRect(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _row('مريم أشرف — ملخص المحاضرة الجديدة كامل'),
        _row('كريم عادل — صورة'),
        _row('هدى مصطفى — شكراً على الملاحظات'),
        _row('يوسف طارق — نلتقي بكرة في المكتبة'),
        _row('مساعد دايرة — جاهز أساعدك'),
        _row('سلمى حسن — الامتحان يوم الأحد'),
      ]))),
      const Positioned(left: 60, top: 150, child: GlassSquareButton(icon: Icons.add_comment_rounded, onTap: null)),
    ]);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('s'),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MaterialApp(theme: harnessTheme(), home: Scaffold(backgroundColor: const Color(0xFF111620), body: body)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('s')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 1.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/fab_iso.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
  });
}
