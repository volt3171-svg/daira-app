import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

Map<String, dynamic> _m(Map<String, dynamic> extra) {
  return <String, dynamic>{
    'id': 1,
    'text': '',
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'sender_name': 'محمود عبد الرحمن',
    'sender_plan': 'plus',
  }..addAll(extra);
}

Widget _bubble(Map<String, dynamic> m, {required bool mine}) {
  return Bubble(m: m, mine: mine, showName: !mine, readUpTo: null, onLong: () {});
}

void main() {
  testWidgets('sticker in chat', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360, 470);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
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
                    _bubble(_m({'text': 'مين جاي يذاكر بكرة؟'}), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_m({'sticker': 'bear_05'}), mine: false),
                    const SizedBox(height: 10),
                    _bubble(_m({'sticker': 'bear_12'}), mine: true),
                    const SizedBox(height: 10),
                    _bubble(_m({'text': 'أنا كمان، هجيب الملخص.'}), mine: false),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(Scaffold));
      await precacheImage(const AssetImage('assets/stickers/05.png'), ctx);
      await precacheImage(const AssetImage('assets/stickers/12.png'), ctx);
    });
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/sticker_chat.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    await tester.pump();
  });
}
