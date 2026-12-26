import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

Widget chip(String name, bool pdf) {
  final t = const Color(0xFF8A93A6);
  return Container(
    padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 6, 7),
    decoration: BoxDecoration(color: const Color(0xFF232733), borderRadius: BorderRadius.circular(14)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(pdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined, size: 15, color: t),
      const SizedBox(width: 7),
      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
      const SizedBox(width: 4),
      Icon(Icons.close_rounded, size: 14, color: t),
    ]),
  );
}

void main() {
  testWidgets('composer card', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392 * 3.0, 460 * 3.0);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    const card = Color(0xFF161922);
    const field = Color(0xFF1F2330);
    const hint = Color(0xFF8A93A6);
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        home: Scaffold(
          backgroundColor: const Color(0xFF0E1116),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white24)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    chip('ملخص الفيزياء.pdf', true), const SizedBox(width: 8),
                    chip('مسألة ٣.jpg', false), const SizedBox(width: 8),
                    chip('امتحان ٢٠٢٤.pdf', true), const SizedBox(width: 8),
                    chip('شرح الدالة.jpg', false),
                  ]),
                ),
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: field, borderRadius: BorderRadius.circular(16)),
                  child: const Row(children: [
                    Expanded(child: Text('اكتب رسالة...', style: TextStyle(fontSize: 14.5, color: hint))),
                    Icon(Icons.attach_file_rounded, size: 20, color: hint),
                  ]),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(width: 38, height: 38, decoration: const BoxDecoration(color: kSlate, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_upward_rounded, size: 19, color: kInk)),
                ),
              ]),
            ),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await t.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2);
      final by = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/composer_card.png').writeAsBytesSync(by!.buffer.asUint8List());
    });
  });
}
