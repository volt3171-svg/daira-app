// معاينات بنود النمو على 360dp: ترتيب الأسبوع، شيت المشاركة، وتنبيهات النقاط.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/screens/study_tab.dart';
import 'package:app/share_sheet.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> studyLeaderboard(String scope) async => {
        'week_start': '2026-12-13T00:00:00Z',
        'scope': scope,
        'city': 'المحلة الكبرى',
        'school': 'ثانوية المحلة',
        'my_rank': 7,
        'my_minutes': 95,
        'rows': [
          {'name': 'مصطفى سيد', 'minutes': 520, 'rank': 1, 'mine': false, 'photo': null},
          {'name': 'محمود عبد الرحمن', 'minutes': 430, 'rank': 2, 'mine': false, 'photo': null},
          {'name': 'كريم فتحي', 'minutes': 310, 'rank': 3, 'mine': false, 'photo': null},
          {'name': 'أحمد مصطفى', 'minutes': 240, 'rank': 4, 'mine': false, 'photo': null},
        ],
      };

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

Widget _wrap(AppState st, String lang, Widget child) => RepaintBoundary(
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
            child: GlassBackground(child: child),
          ),
        ),
      ),
    );

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('leaderboard $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_wrap(st, lang, const StudyRankScreen()));
      for (var i = 0; i < 8; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/growth-lb-$lang.png');
    });

    testWidgets('share sheet $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_wrap(st, lang, Builder(builder: (ctx) => Scaffold(
        body: Center(child: FilledButton(onPressed: () {
          showShareSheet(ctx, kind: 'spot', id: 1, name: lang == 'ar' ? 'مكتبة المحلة العامة' : 'El Mahalla Public Library');
        }, child: const Text('share'))),
      ))));
      await t.pump();
      await t.tap(find.text('share'));
      for (var i = 0; i < 12; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/growth-share-$lang.png');
    });

    testWidgets('bonus toast $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 420);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_wrap(st, lang, Builder(builder: (ctx) => Scaffold(
        body: Center(child: FilledButton(onPressed: () {
          toast(ctx, T('open_bonus_toast').replaceAll('{n}', '100'), kind: ToastKind.done);
        }, child: const Text('go'))),
      ))));
      await t.pump();
      await t.tap(find.text('go'));
      for (var i = 0; i < 14; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/growth-toast-$lang.png');
    });
  }
}
