import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _S extends AppState {
  _S() {
    me = {'id': 'preview', 'name': 'عبدالرحمن'};
    ready = true;
    convs = [
      {'id': 1, 'type': 'dm', 'name': 'محمود عبد الرحمن', 'unread': 2, 'last': {'text': 'تمام نتقابل بكرة', 'created_at': DateTime.now().toIso8601String(), 'sender_name': 'محمود'}},
      {'id': 2, 'type': 'group', 'name': 'شلة المذاكرة', 'unread': 0, 'last': {'text': 'الملخص في الملفات', 'created_at': DateTime.now().toIso8601String(), 'sender_name': 'سلمى'}},
    ];
  }
}

void main() {
  testWidgets('fab glass', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: st,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            home: Scaffold(
              backgroundColor: const Color(0xFF070B0D),
              body: Stack(children: [
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [const Color(0xFF123A2C), const Color(0xFF1B2A4A), const Color(0xFF2A1B3A)])))),
                Positioned.fill(child: Padding(padding: const EdgeInsets.fromLTRB(0, 200, 0, 0),
                  child: DecoratedBox(decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05))))),
                Positioned(bottom: 90, left: 16, child: Row(children: [
                  GlassSquareButton(icon: Icons.add_comment_rounded, onTap: () {}),
                  const SizedBox(width: 16),
                  GlassPillButton(icon: Icons.add_rounded, label: 'مجموعة جديدة', onTap: () {}),
                ])),
              ]),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/fab_glass.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/fab_normal.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    await tester.pump();
  });
}
