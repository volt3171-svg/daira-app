// معاينة هيدر «الناس» بالبحث الجديد على 360dp: الحالة العادية + حالة البحث المفتوح.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/people.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import '_harness.dart';

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });

void main() {
  testWidgets('people header states at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: PeopleScreen(),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-people-head-a.png');

    await t.tap(find.byIcon(Icons.search_rounded));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'abdo');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-people-head-b.png');
  });
}
