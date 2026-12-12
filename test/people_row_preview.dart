// معاينة صفوف نتيجة البحث في «الناس» على 360dp. تشغيل: flutter test test/people_row_preview.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/people.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:provider/provider.dart';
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

Widget _btn(String label) => FilledButton.tonal(
      style: friendBtnStyle(),
      onPressed: () {},
      child: Text(label),
    );

void main() {
  testWidgets('people search rows at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 620);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              children: [
                PersonRow(
                  user: const {'name': 'momo', 'username': 'abdo', 'city': 'المحلة', 'school': 'ثانوية'},
                  action: _btn('أضف صاحب'),
                ),
                PersonRow(
                  user: const {'name': 'عبود تاب', 'username': 'abdoahmed', 'city': 'سمنود'},
                  action: _btn('قبول'),
                ),
                PersonRow(
                  user: const {'name': 'ABDO', 'username': 'uls'},
                  action: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'اتكلم',
                      icon: const Icon(Icons.chat_bubble_outline_rounded, color: kPrimary, size: 20),
                      onPressed: () {},
                    ),
                    IconButton(
                      tooltip: 'شيل',
                      icon: const Icon(Icons.person_remove_outlined, color: kPink, size: 20),
                      onPressed: () {},
                    ),
                  ]),
                ),
                PersonRow(
                  user: const {
                    'name': 'عبد الرحمن محمد السيد إبراهيم الطويل',
                    'username': 'abdulrahman_2010',
                    'city': 'المحلة الكبرى',
                  },
                  action: _btn('أضف صاحب'),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    ));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-people-row.png');
  });
}
