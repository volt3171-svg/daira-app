import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/screens/signup_suggestions.dart';
import 'package:app/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('signup suggestions $lang', (t) async {
      await loadPreviewFonts();
      gLang = lang;
      final ar = lang == 'ar';
      var clicks = 0, continued = false;
      final key = GlobalKey();
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: SignupSuggestions(
              groups: [
                SignupSuggestion(
                  ar ? 'مذاكرة طوخ' : 'Toukh Study Group',
                  ar ? 'في منطقتك' : 'In your area',
                  Icons.location_on_rounded,
                  'suggest_join',
                  () async {
                    clicks++;
                  },
                ),
                SignupSuggestion(
                  ar ? 'نادي القراية' : 'Reading Club',
                  ar ? 'جروب عام نشط' : 'Active public group',
                  Icons.groups_rounded,
                  'suggest_join',
                  () async {
                    clicks++;
                  },
                ),
              ],
              people: [
                SignupSuggestion(
                  ar ? 'مريم أحمد' : 'Mariam Ahmed',
                  ar ? 'في نفس المدرسة' : 'At your school',
                  Icons.person_outline_rounded,
                  'suggest_add',
                  () async {
                    clicks++;
                  },
                ),
              ],
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '/downloads/signup-suggestions-$lang.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
      await t.tap(find.text(T('suggest_join')).first);
      await t.pumpAndSettle();
      expect(clicks, 1);
      expect(find.byTooltip(T('suggest_done')), findsOneWidget);
      await t.tap(find.text(T('suggest_skip')));
      expect(continued, isTrue);
    });
  }
}
