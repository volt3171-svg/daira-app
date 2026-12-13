// معاينة شاشة «تواصل معنا» على 360dp.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });

void main() {
  testWidgets('contact screen at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: GlassBackground(child: SafeArea(child: ContactScreen())),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-contact.png');
  });
}
