// معاينة شيت المشاركة بعد إضافة سطر تحميل التطبيق، عربي وإنجليزي على 360dp.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/share_sheet.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> myInvite() async => {'code': 'DAIRA8BE8E', 'max_uses': 10, 'uses': 3};
}

class _P extends AppState {
  final _f = _FakeApi();
  _P(String l) {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'uls', 'role': 'user', 'photo': null};
    lang = l;
    gLang = l;
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      File(path).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('share message $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: st,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Directionality(
              textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: Scaffold(
                body: Center(child: FilledButton(onPressed: () {
                  showShareSheet(t.element(find.byType(Scaffold)),
                      kind: 'profile', id: 'me', name: lang == 'ar' ? 'عبدالله أحمد' : 'Abdullah Ahmed');
                }, child: const Text('share'))),
              ),
            ),
          ),
        ),
      ));
      await t.pump();
      await t.tap(find.text('share'));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await _shoot(t, '/tmp/share-msg-$lang.png');
    });
  }
}
