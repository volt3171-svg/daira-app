import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

void main() {
  testWidgets('time bidi variants', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(390 * 3, 700);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    const s = '20 س 30 د';
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('1 plain rtl:', style: TextStyle(fontSize: 11)),
                const Text(s, style: TextStyle(fontSize: 16)),
                const SizedBox(height: 10),
                const Text('2 ltr:', style: TextStyle(fontSize: 11)),
                const Text(s, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 16)),
                const SizedBox(height: 10),
                const Text('3 marks:', style: TextStyle(fontSize: 11)),
                const Text('\u202A20 س 30 د\u202C', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 10),
                const Text('4 row ltr:', style: TextStyle(fontSize: 11)),
                const Row(textDirection: TextDirection.ltr, mainAxisSize: MainAxisSize.min, children: [
                  Text('20', style: TextStyle(fontSize: 16)),
                  Text(' س ', style: TextStyle(fontSize: 16)),
                  Text('30', style: TextStyle(fontSize: 16)),
                  Text(' د', style: TextStyle(fontSize: 16)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/bidi.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
