import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/message_context_menu.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('menu open and close strip', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(600, 1200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    ui.Image? img;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(Uint8List.fromList(File('/tmp/tall.png').readAsBytesSync()));
      img = (await codec.getNextFrame()).image;
    });
    SignedImage.debugBuilder = (path, fit) => RawImage(image: img, fit: fit);
    final now = DateTime.now().toUtc().toIso8601String();
    final msg = {'id': 1, 'text': '', 'image': 'tall.png', 'created_at': now, 'sender_name': 'momo'};
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false, theme: harnessTheme(), locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: Scaffold(
            backgroundColor: const Color(0xFF0E1119),
            body: SafeArea(child: ListView(padding: const EdgeInsets.all(12), children: [
              Bubble(m: {'id': 2, 'text': 'تمام يا صاحبي', 'created_at': now}, mine: false, showName: false, readUpTo: null, onLong: () {}),
              const SizedBox(height: 8),
              Bubble(key: key, m: msg, mine: false, showName: false, readUpTo: null, onLong: () {}),
            ])),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byKey(key));
    final rb = tester.renderObject<RenderBox>(find.descendant(of: find.byKey(key), matching: find.byType(GestureDetector)).first);
    final rect = rb.localToGlobal(Offset.zero) & rb.size;
    final frames = <ui.Image>[];
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    Future<void> grab() async {
      await tester.runAsync(() async { frames.add(await boundary.toImage(pixelRatio: 0.7)); });
    }
    showMessageContextMenu(ctx, anchor: rect, mine: true, hasText: false, hasImage: true,
        bubble: Bubble(m: msg, mine: false, showName: false, readUpTo: null, onLong: () {}));
    await tester.pump();
    await grab();
    for (final ms in [30, 40, 50, 50, 70]) { await tester.pump(Duration(milliseconds: ms)); await grab(); }
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Scaffold).last), rootNavigator: true).pop();
    await tester.pump();
    for (final ms in [40, 50, 50, 60, 80]) { await tester.pump(Duration(milliseconds: ms)); await grab(); }
    await tester.pumpAndSettle();
    final w = frames.first.width, h = frames.first.height;
    final rec = ui.PictureRecorder();
    final cv = Canvas(rec);
    for (var i = 0; i < frames.length; i++) {
      cv.drawImage(frames[i], Offset((i % 6) * w.toDouble(), (i ~/ 6) * h.toDouble()), Paint());
    }
    final out = await tester.runAsync(() async {
      final im = await rec.endRecording().toImage(w * 6, h * 2);
      return (await im.toByteData(format: ui.ImageByteFormat.png))!;
    });
    File('/downloads/ios_menu_strip.png').writeAsBytesSync(out!.buffer.asUint8List());
  });
}
