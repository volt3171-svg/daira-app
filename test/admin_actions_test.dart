import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/profile.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('admin actions sheet', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360 * 2.0, 640 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    final s = AppState();
    s.me = {'id': 'me', 'name': 'ABDO', 'role': 'super_admin'};
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false, theme: harnessTheme(), locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: const Scaffold(backgroundColor: Color(0xFF111620), body: Align(alignment: Alignment.bottomCenter,
            child: AdminUserActions(userId: 'u1', name: 'مريم أشرف'))),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/admin_actions.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
  });
}
