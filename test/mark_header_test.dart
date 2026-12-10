import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

Future<void> _shot(WidgetTester t, String path) async {
  final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('رأس شاشة المساعد: العلامة بتلف وهي في مكانها', (tester) async {
    tester.view.physicalSize = const Size(360, 70);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF14181F),
        body: RepaintBoundary(
          key: const ValueKey('shot'),
          child: Container(
            color: const Color(0xFF14181F),
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: const [
              SizedBox(width: 46, height: 46, child: Center(child: LiveMark(size: 42, dark: true))),
              SizedBox(width: 10),
              Text('مساعد دايرة', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 3; i++) {
      await _shot(tester, '/downloads/mark_hdr$i.png');
      await tester.pump(const Duration(milliseconds: 500));
    }
  });
}
