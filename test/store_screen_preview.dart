// معاينة شاشة المتجر الحقيقية على 360dp. تشغيل: flutter test test/store_screen_preview.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/store.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Map<String, dynamic> _data({required int points, required bool mult, bool trial = true}) => {
      'points': points,
      'multiplier': mult,
      'plan': 'free',
      'today': 46,
      'breakdown': const [],
      'trial': {'eligible': trial, 'active': false},
      'products': [
        {
          'id': 1,
          'name': 'بلس شهر',
          'description': 'رسايل أكتر للمساعد، والباقي كله زي ما هو',
          'price': 4900,
          'kind': 'plus',
          'days': 30,
        },
        {
          'id': 2,
          'name': 'برو شهر',
          'description': 'كل حاجة في بلس + رسايل من غير حد يومي + ملفات أكبر + شارة Pro + أولوية في المذاكرة',
          'price': 12900,
          'kind': 'pro',
          'days': 30,
        },
      ],
    };

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });

void main() {
  testWidgets('store screen at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final c in [
      ('a', 1240, true),
      ('b', 5200, false),
    ]) {
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StoreScreen(key: ValueKey(c.$1), debugData: _data(points: c.$2, mult: c.$3)),
          ),
        ),
      ));
      await t.pumpAndSettle();
      await _shoot(t, '/tmp/daira-store-real-${c.$1}.png');
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
