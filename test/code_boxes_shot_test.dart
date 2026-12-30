import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/moments.dart';
import 'package:app/screens/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '_harness.dart';

/// رندر شاشة كود استعادة كلمة السر (٦ خانات) بمقاس شاشة صاحب المشروع.
Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  late AppState s;

  Future<void> boot(WidgetTester t) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    s = AppState()
      ..me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo'}
      ..prefs = prefs
      ..ready = true;
    s.appearance = 2;
    s.setGlass(true);
    t.view.physicalSize = const Size(1080, 2191);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Widget app(Widget child) => RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: s,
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
            home: Directionality(textDirection: TextDirection.rtl, child: child),
          ),
        ),
      );

  testWidgets('كود الاستعادة ٦ خانات - فاضي', (t) async {
    await boot(t);
    await t.pumpWidget(app(const ForgotPasswordScreen(initial: 'abdo@daira.app', initialStep: 1)));
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField).first, '482');
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, 'code_6_partial');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('كود الاستعادة ٦ خانات - مكتمل', (t) async {
    await boot(t);
    await t.pumpWidget(app(const ForgotPasswordScreen(
        initial: 'abdo@daira.app', initialStep: 1, initialCode: '482913')));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'code_6_filled');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('كود الاستعادة على شاشة ضيقة ٣٢٠', (t) async {
    await boot(t);
    t.view.physicalSize = const Size(960, 1707);
    await t.pumpWidget(app(const ForgotPasswordScreen(
        initial: 'abdo@daira.app', initialStep: 1, initialCode: '482913')));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'code_6_narrow320');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('لصق الكود كامل في خانة واحدة بيوزعه على الستة', (t) async {
    final ctrl = TextEditingController();
    var filled = 0;
    await t.pumpWidget(MaterialApp(
      theme: harnessTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(18),
            child: CodeBoxes(controller: ctrl, onFilled: () => filled++),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));
    await t.enterText(find.byType(TextField).first, '482');
    await t.pump(const Duration(milliseconds: 120));
    expect(ctrl.text, '482');
    expect(filled, 0);
    await t.enterText(find.byType(TextField).at(2), '482913');
    await t.pump(const Duration(milliseconds: 120));
    final boxes = [for (var i = 0; i < 6; i++) t.widget<TextField>(find.byType(TextField).at(i)).controller!.text];
    // ignore: avoid_print
    print('PASTE_CHECK ctrl=${ctrl.text} boxes=${boxes.join()} onFilled=$filled');
    expect(ctrl.text, '482913');
    expect(boxes.join(), '482913');
    expect(filled, 1);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
