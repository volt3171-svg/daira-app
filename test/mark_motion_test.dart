import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

Future<List<int>> _shot(WidgetTester tester, String path) async {
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  late List<int> out;
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    out = bytes.buffer.asUint8List();
  });
  return out;
}

void main() {
  testWidgets('العلامة بتتحرك: الحلقة بتلف واللمعة بتلمع', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        backgroundColor: Color(0xFF0F1518),
        body: Center(
          child: RepaintBoundary(key: ValueKey('shot'), child: LiveMark(size: 180, dark: true)),
        ),
      ),
    ));
    final frames = <String>[];
    final hashes = <int>[];
    for (var i = 0; i < 4; i++) {
      final bytes = await _shot(tester, '/downloads/mark_t$i.png');
      frames.add('/downloads/mark_t$i.png');
      hashes.add(bytes.fold<int>(17, (a, b) => (a * 31 + b) & 0x7fffffff));
      await tester.pump(const Duration(milliseconds: 350));
    }
    debugPrint('hashes: $hashes');
    expect(hashes.toSet().length, 4, reason: 'كل فريم لازم يختلف عن اللي قبله');
  });
}
