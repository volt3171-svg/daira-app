import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/message_actions.dart';
import 'package:app/screens/message_context_menu.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  for (final after in [false, true]) {
    testWidgets('menu ${after ? 'after' : 'before'}', (tester) async {
      await loadPreviewFonts();
      tester.view.physicalSize = const Size(1080, 2000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      ui.Image? img;
      await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(File('/tmp/tall.png').readAsBytesSync()));
        img = (await codec.getNextFrame()).image;
      });
      SignedImage.debugBuilder = (path, fit) => RawImage(image: img, fit: fit);
      final now = DateTime.now().toUtc().toIso8601String();
      final msg = {'id': 1, 'text': '', 'image': 'tall.png', 'created_at': now, 'sender_name': 'momo'};
      final other = {'id': 2, 'text': 'تمام يا صاحبي، بعتلك الملخص', 'created_at': now, 'sender_name': 'momo'};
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
                Bubble(m: other, mine: false, showName: false, readUpTo: null, onLong: () {}),
                const SizedBox(height: 8),
                Bubble(key: key, m: msg, mine: false, showName: false, readUpTo: null, onLong: () {}),
                const SizedBox(height: 8),
                Bubble(m: {'id': 3, 'text': 'شكرا', 'created_at': now}, mine: true, showName: false, readUpTo: null, onLong: () {}),
              ])),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final ctx = tester.element(find.byKey(key));
      final rb = tester.renderObject<RenderBox>(find.descendant(of: find.byKey(key), matching: find.byType(GestureDetector)).first);
      final rect = rb.localToGlobal(Offset.zero) & rb.size;
      if (after) {
        showMessageContextMenu(ctx, anchor: rect, mine: true, hasText: false, hasImage: true,
            bubble: Bubble(m: msg, mine: false, showName: false, readUpTo: null, onLong: () {}));
      } else {
        showModalBottomSheet<String>(context: ctx, backgroundColor: Colors.transparent,
            builder: (_) => MessageActionsSheet(mine: true, onPick: (_) {}));
      }
      await tester.pumpAndSettle();
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await tester.runAsync(() async {
        final im = await b.toImage(pixelRatio: 1.5);
        final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/ios_menu_${after ? 'after' : 'before'}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
