import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/api.dart';
import 'package:app/screens/push_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '_harness.dart';

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('notification permission card ($lang) and both choices', (t) async {
      await loadPreviewFonts();
      final state = AppState()..lang = lang;
      final shot = GlobalKey();
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      bool? picked;
      await t.pumpWidget(RepaintBoundary(
        key: shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: Locale(lang),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: Builder(builder: (context) => Center(child: TextButton(
            onPressed: () async => picked = await showPushPermission(context, state),
            child: const SizedBox(width: 10, height: 10),
          )))),
        ),
      ));
      await t.tap(find.byType(TextButton));
      await t.pumpAndSettle();
      final title = find.text(state.t('push_prompt_title'));
      expect(title, findsOneWidget);
      expect(t.widget<Text>(title).style?.fontWeight, FontWeight.w800);
      expect(find.text(state.t('push_prompt_body')), findsOneWidget);
      await t.runAsync(() async {
        final boundary = shot.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/daira-push-prompt-$lang.png').writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
      await t.tap(find.text(state.t('push_prompt_later')));
      await t.pumpAndSettle();
      expect(picked, isFalse);
      await t.tap(find.byType(TextButton));
      await t.pumpAndSettle();
      await t.tap(find.text(state.t('push_prompt_allow')));
      await t.pumpAndSettle();
      expect(picked, isTrue);
    });
  }
}
