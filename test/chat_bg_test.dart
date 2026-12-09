import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';
import 'package:app/screens/chat.dart' show ChatWallpaper;

void main() {
  testWidgets('bg chat images: tall and wide', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    ui.Image? tallImg, wideImg;
    await tester.runAsync(() async {
      Future<ui.Image> dec(List<int> b) async {
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(b));
        return (await codec.getNextFrame()).image;
      }
      tallImg = await dec(File('/tmp/tall.png').readAsBytesSync());
      wideImg = await dec(File('/tmp/wide.png').readAsBytesSync());
    });
    SignedImage.debugBuilder = (path, fit) =>
        RawImage(image: path.contains('tall') ? tallImg : wideImg, fit: fit);

    final now = DateTime.now().toUtc().toIso8601String();
    Map<String, dynamic> img(String name, {String text = ''}) =>
        {'id': 1, 'text': text, 'image': name, 'created_at': now, 'sender_name': 'محمود'};

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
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
            appBar: AppBar(title: const Text('مريم أشرف')),
            body: ChatWallpaper(child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Bubble(m: img('tall.png'), mine: false, showName: false, readUpTo: null, onLong: () {}),
                  const SizedBox(height: 10),
                  Bubble(m: img('wide.png'), mine: true, showName: false, readUpTo: null, onLong: () {}),
                  const SizedBox(height: 10),
                  Bubble(
                    m: {'id': 2, 'text': 'دي رسالة نص عادي بس، عشان تشوف الشكل جانب بعضه.', 'created_at': now, 'sender_name': 'محمود'},
                    mine: false,
                    showName: false,
                    readUpTo: null,
                    onLong: () {},
                  ),
                  const SizedBox(height: 10),
                  Bubble(
                    m: img('wide.png', text: 'شوف الصورة دي'),
                    mine: false,
                    showName: false,
                    readUpTo: null,
                    onLong: () {},
                  ),
                ],
              ),
            )),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 3);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chat_bg_regular.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    SignedImage.debugBuilder = null;
  });
}
