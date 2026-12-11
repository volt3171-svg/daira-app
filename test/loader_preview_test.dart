import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';
import '_harness.dart';

Widget _screen() => AppBackground(child: const LoadingScreen());

void main() {
  testWidgets('شاشة التحميل الموحّدة', (tester) async {
    await loadPreviewFonts();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    const dir = '/tmp/loader_shot';
    Directory(dir).createSync(recursive: true);
    for (var i = 0; i < 60; i++) {
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: Directionality(textDirection: TextDirection.rtl, child: _screen()),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/f${i.toString().padLeft(3, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  }, timeout: const Timeout(Duration(minutes: 6)));
}
