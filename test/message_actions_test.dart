import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/screens/message_actions.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('message actions sheet', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Stack(children: [
            Positioned.fill(child: Container(color: const Color(0xFF0E1116))),
            Align(
              alignment: Alignment.bottomCenter,
              child: MessageActionsSheet(mine: true, onPick: (_) {}),
            ),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 3);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/message_actions.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
