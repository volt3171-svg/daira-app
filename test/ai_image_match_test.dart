import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/ai.dart';
import 'package:app/screens/chat.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {}

class _S extends AppState {
  final _f = _FakeApi();
  _S() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240};
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> shot(WidgetTester tester, String path) async {
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  final img = await b.toImage(pixelRatio: 2);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

Widget app(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: harnessTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );

void main() {
  testWidgets('مقارنة فقاعة الصورة مع شات الأصدقاء', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ui.Image? pic;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(File('/downloads/image-7056461f.jpg').readAsBytesSync());
      pic = (await codec.getNextFrame()).image;
    });
    SignedImage.debugBuilder = (path, fit) => RawImage(image: pic, fit: fit);

    final b64 = base64Encode(File('/downloads/image-7056461f.jpg').readAsBytesSync());
    final dataUrl = 'data:image/jpeg;base64,$b64';
    final now = DateTime.now().toIso8601String();

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: st,
        child: app(Column(children: [
          Container(
            color: const Color(0xFF14161A),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('شات الأصدقاء / الجروبات', style: TextStyle(fontSize: 11, color: Color(0xFF9AA0A6))),
              const SizedBox(height: 8),
              Bubble(m: {'id': 1, 'text': 'ودي كمان', 'image': 'x.jpg', 'created_at': now, 'sender_name': 'محمود'},
                  mine: true, showName: false, readUpTo: null, onLong: () {}),
            ]),
          ),
          const Divider(height: 2, thickness: 2, color: Color(0xFF2A2E35)),
          Expanded(child: AiScreen(previewMessages: [
            {'id': -1, 'role': 'user', 'content': 'ودي كمان', 'image': dataUrl},
          ])),
        ])),
      ),
    ));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async => Future.delayed(const Duration(milliseconds: 400)));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() => shot(tester, '/downloads/ai_image_match.png'));
  });
}
