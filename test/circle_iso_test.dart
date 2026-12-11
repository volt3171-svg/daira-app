import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

void main() {
  testWidgets('circle', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(400, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    final body = Stack(children: [
      Positioned.fill(child: ClipRect(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final t in ['مريم أشرف — الملخص وصل', 'كريم عادل — تمام', 'هدى مصطفى — شكراً'])
          Container(padding: const EdgeInsets.all(14), child: Text(t, style: const TextStyle(fontSize: 15, color: Colors.white70))),
      ]))),
      const Positioned(left: 40, top: 60, child: GlassCircleButton(icon: Icons.send_rounded, onTap: null)),
      const Positioned(left: 120, top: 60, child: GlassSquareButton(icon: Icons.add_comment_rounded, size: 44, radius: 14, iconSize: 20, onTap: null)),
      const Positioned(left: 200, top: 60, child: GlassPillButton(icon: Icons.add_rounded, label: 'مجموعة جديدة', onTap: null)),
    ]);
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('s'), child: Directionality(textDirection: TextDirection.ltr,
      child: MaterialApp(theme: harnessTheme(), home: Scaffold(backgroundColor: const Color(0xFF111620), body: body)))));
    await tester.pump(const Duration(milliseconds: 200));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('s')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/fab_family.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
  });
}
