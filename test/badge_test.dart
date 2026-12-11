import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import '_harness.dart';

Map<String, dynamic> _msg(String name, String plan, String text, String now) {
  return <String, dynamic>{
    'id': 1,
    'text': text,
    'created_at': now,
    'sender_name': name,
    'sender_plan': plan,
  };
}

Widget _bubble(Map<String, dynamic> m, {required bool mine}) {
  return Bubble(m: m, mine: mine, showName: !mine, readUpTo: null, onLong: () {});
}

void main() {
  testWidgets('badge', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360, 470);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now().toUtc().toIso8601String();
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: AppState(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            home: Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: <Widget>[
                    _bubble(_msg('سلمى عبد الرحمن', 'free', 'مين جاي بكرة يذاكر؟', now), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_msg('محمود عبد الرحمن', 'plus', 'أنا جاي بعد المغرب.', now), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_msg('هدى سامي', 'pro', 'أنا كمان، هجيب الملخص.', now), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_msg('منة الله حسن', 'plus', 'تمام نتقابل في غرفة المذاكرة الساعة ٦.', now), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_msg('عبدالرحمن', 'pro', 'أنا هفتح الغرفة.', now), mine: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/badge_preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    await tester.pump();
  });
}
