import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

void main() {
  testWidgets('attach drawer', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392 * 3.0, 420 * 3.0);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final items = <Map<String, dynamic>>[
      {'name': 'ملخص الفيزياء.pdf', 'kind': 'pdf'},
      {'name': 'مسألة ٣.jpg', 'kind': 'img'},
      {'name': 'امتحان ٢٠٢٤.pdf', 'kind': 'pdf'},
      {'name': 'شرح الدالة.jpg', 'kind': 'img'},
    ];
    final dark = true;
    final fieldBg = const Color(0xFF1F2330);
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        home: Scaffold(
          backgroundColor: const Color(0xFF14161F),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AttachDrawer(items: items, onRemove: (_) {}),
              Container(
                color: dark ? const Color(0xFF14161F) : Colors.white,
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(width: 44, height: 44, decoration: BoxDecoration(color: fieldBg, shape: BoxShape.circle),
                    child: const Icon(Icons.attach_file_rounded, size: 20, color: Color(0xFF8A93A6))),
                  const SizedBox(width: 8),
                  Expanded(child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(22)),
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text('اسأل مساعد دايرة', style: TextStyle(fontSize: 15, color: Color(0xFF8A93A6)))),
                  )),
                  const SizedBox(width: 8),
                  SizedBox(width: 44, height: 44, child: Container(
                    decoration: const BoxDecoration(color: kSlate, shape: BoxShape.circle),
                    child: const Icon(Icons.send_rounded, size: 19, color: kInk),
                  )),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await t.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2);
      final by = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/attach_drawer.png').writeAsBytesSync(by!.buffer.asUint8List());
    });
  });
}
