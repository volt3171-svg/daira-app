// معاينات شيتات الغرفة بعد تعريب النصوص، عربي وإنجليزي على 360dp.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/screens/voice_sheets.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {}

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
    testWidgets('room sheets $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 1500);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final members = [
        {'name': lang == 'ar' ? 'مصطفى سيد' : 'Mostafa Sayed', 'host': true},
        {'name': lang == 'ar' ? 'كريم فتحي' : 'Karim Fathy'},
        {'name': lang == 'ar' ? 'محمود عبد الرحمن' : 'Mahmoud Abdelrahman'},
      ];
      await t.pumpWidget(_wrap(st, lang, Builder(builder: (ctx) => Scaffold(
        body: SingleChildScrollView(child: Column(children: [
          VoiceInviteSheet(code: 'DAIRA8BE8E', members: members, onCopy: () {}, onShare: () {}),
          VoiceMenuSheet(name: lang == 'ar' ? 'جروب الكيميا' : 'Chemistry group',
            subject: lang == 'ar' ? 'كيميا' : 'Chemistry', members: 3, minutes: 42, code: 'DAIRA8BE8E',
            onCopy: () {}, onLeave: () {}, onBubble: () {}),
          VoiceChatSheet(notes: [
            {'name': lang == 'ar' ? 'مصطفى' : 'Mostafa', 'time': '8:15', 'text': lang == 'ar' ? 'مين حل المسألة ٥؟' : 'Who solved question 5?'},
            {'name': lang == 'ar' ? 'كريم' : 'Karim', 'time': '8:16', 'text': lang == 'ar' ? 'أنا خلصتها' : 'I finished it'},
          ], onSend: (_) {}),
        ])),
      ))));
      await t.pump();
      for (var i = 0; i < 12; i++) { await t.pump(const Duration(milliseconds: 100)); }
      await _shoot(t, '/tmp/l10n-rooms-$lang.png');
    });
  }
}
