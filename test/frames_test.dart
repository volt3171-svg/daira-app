import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {}

class _S extends AppState {
  final _f = _FakeApi();
  _S() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'role': 'super_admin'};
    ready = true;
  }
  @override
  Api get api => _f;
}

void main() {
  testWidgets('الإطارات', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    const ids = <String?>[null, 'mint', 'gold', 'ink', 'owner'];
    const labels = ['من غير إطار', 'أخضر دايرة', 'دهبي', 'كريمي هادي', 'تاج دايرة (برو)'];
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: st,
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
            body: Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('إطارات صورة البروفايل', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (var i = 0; i < ids.length; i++)
                    Column(children: [
                      FramedAvatar(photo: null, name: ['ع', 'م', 'س', 'ن', 'د'][i], size: 46, frame: ids[i]),
                      const SizedBox(height: 6),
                      SizedBox(width: 62, child: Text(labels[i], textAlign: TextAlign.center, maxLines: 2,
                        style: TextStyle(fontSize: 9.5, height: 1.3, color: const Color(0xFF9AA0A6)))),
                    ]),
                ]),
                const SizedBox(height: 22),
                Text('في الأحجام اللي بتظهر بيها', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final sz in [24.0, 30.0, 40.0, 56.0, 72.0])
                    Padding(padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        FramedAvatar(photo: null, name: 'عبدالرحمن', size: sz, frame: 'owner'),
                        const SizedBox(height: 5),
                        Text('${sz.round()}', style: TextStyle(fontSize: 9.5, color: const Color(0xFF9AA0A6))),
                      ])),
                ]),
                const SizedBox(height: 20),
                Text('شكل الاختيار في الشيت', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final f in kFrames.entries)
                    ListTile(
                      dense: true,
                      leading: FramedAvatar(photo: null, name: 'عبدالرحمن', size: 30, frame: f.key),
                      title: Text({'mint': 'أخضر دايرة', 'gold': 'دهبي', 'ink': 'كريمي هادي', 'owner': 'تاج دايرة'}[f.key]!,
                        style: const TextStyle(fontSize: 13.5)),
                      trailing: f.key == 'gold' ? const Icon(Icons.check_rounded, color: kSlate, size: 18) : null,
                    ),
                ])),
              ]),
            ),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/frames_preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
