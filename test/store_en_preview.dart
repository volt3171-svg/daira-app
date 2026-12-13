// المتجر على 360dp في العربي والإنجليزي: النصوص والأرقام والفواصل.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/store.dart';
import 'package:app/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Map<String, dynamic> _data(String lang) => {
      'points': 50000,
      'multiplier': true,
      'plan': 'free',
      'today': 46,
      'breakdown': const [],
      'trial': {'eligible': true, 'active': false},
      'products': [
        {
          'id': 1,
          'name': lang == 'ar' ? 'بلس شهر' : 'Plus monthly',
          'description': lang == 'ar'
              ? 'رسايل أكتر للمساعد، والباقي كله زي ما هو'
              : 'More assistant messages, everything else stays the same',
          'price': 4900,
          'kind': 'plus',
          'days': 30,
        },
        {
          'id': 2,
          'name': lang == 'ar' ? 'برو شهر' : 'Pro monthly',
          'description': lang == 'ar'
              ? 'كل حاجة في بلس + رسايل من غير حد يومي + ملفات أكبر + شارة Pro + أولوية في المذاكرة'
              : 'Everything in Plus + no daily message cap + bigger files + Pro badge',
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
  for (final lang in ['ar', 'en']) {
    testWidgets('store $lang at 360dp', (t) async {
      await loadPreviewFonts();
      gLang = lang;
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: StoreScreen(key: ValueKey(lang), debugData: _data(lang)),
          ),
        ),
      ));
      await t.pumpAndSettle();
      await _shoot(t, '/tmp/store-$lang.png');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    });
  }
}
