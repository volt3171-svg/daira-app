// معاينة شاشة اليوزرنيم الجديدة على عرض ٣٦٠.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/people.dart';
import '_harness.dart';

void main() {
  testWidgets('username screen', (tester) async {
    await loadPreviewFonts();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Directory('/tmp/uscreen').createSync(recursive: true);

    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          navigatorKey: nav,
          debugShowCheckedModeBanner: false,
          theme: () {
            final b = harnessTheme();
            return b.copyWith(textTheme: b.textTheme.apply(fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Sans']));
          }(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: AppBackground(child: Scaffold(backgroundColor: Colors.transparent)),
          ),
        ),
      ),
    ));

    nav.currentState!.push(MaterialPageRoute(builder: (_) => const UsernameScreen()));
    for (var f = 0; f < 20; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final rb = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await rb.toImage(pixelRatio: 2.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/uscreen/username.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('BACK=${find.byType(BackButton).evaluate().length} FIELD=${find.byType(TextField).evaluate().length}');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
