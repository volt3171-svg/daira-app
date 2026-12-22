// فحص إن الإنجليزي بقى Plus Jakarta Sans والعربي لسه Tajawal، ومستوى الشارة.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

void main() {
  testWidgets('jakarta check', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360, 200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Widget row(String name, TextDirection d) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: Directionality(
            textDirection: d,
            child: Row(children: [
              nameWithBadge(name, kind: 'verified', badge: 17,
                  style: const TextStyle(fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFFE9EDF3))),
            ]),
          ),
        );
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF0B1220),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            row('ABDO AHMED', TextDirection.ltr),
            row('عبدو أحمد', TextDirection.rtl),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 4);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/jakarta_check.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });
  });
}
