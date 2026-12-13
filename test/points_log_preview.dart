// معاينة شاشة سجل النقاط على 360dp: فيها حركات، وفاضية.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/profile.dart';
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

String _ago(int hours) =>
    DateTime.now().toUtc().subtract(Duration(hours: hours)).toIso8601String();

final _filled = {
  'points': 4820,
  'log': [
    {'id': 40, 'delta': 10, 'reason': 'open', 'created_at': _ago(1)},
    {'id': 39, 'delta': 20, 'reason': 'interact', 'created_at': _ago(2)},
    {'id': 38, 'delta': 10, 'reason': 'active', 'created_at': _ago(3)},
    {'id': 37, 'delta': 10, 'reason': 'open', 'created_at': _ago(26)},
    {'id': 36, 'delta': -12900, 'reason': 'buy:pro', 'created_at': _ago(30)},
    {'id': 35, 'delta': 4900, 'reason': 'buy:plus', 'created_at': _ago(50)},
    {'id': 34, 'delta': 10000, 'reason': 'واسطه', 'created_at': _ago(74)},
  ],
};

const _empty = {'points': 0, 'log': []};

Widget _wrap(Widget child) => RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: GlassBackground(child: SafeArea(child: child)),
          ),
        ),
      ),
    );

void main() {
  testWidgets('points log at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(_wrap(PointsLogScreen(key: const ValueKey('filled'), debugData: Map<String, dynamic>.from(_filled))));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-points-filled.png');

    await t.pumpWidget(_wrap(PointsLogScreen(key: const ValueKey('empty'), debugData: Map<String, dynamic>.from(_empty))));
    await t.pumpAndSettle();
    await _shoot(t, '/tmp/daira-points-empty.png');
  });
}
