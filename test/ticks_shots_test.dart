import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/chats_list.dart';
import '_harness.dart';

Widget _app(Widget home) => RepaintBoundary(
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
          home: home,
        ),
      ),
    );

Future<void> _shot(WidgetTester tester, String path) async {
  final b = tester.firstRenderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  Map<String, dynamic> msg(int id, String text) => {
        'id': id,
        'text': text,
        'sender_id': 'u$id',
        'sender_name': 'يوسف السيد',
        'created_at': '2026-12-08T22:15:00Z',
        'image': null,
        'deleted': false,
      };

  testWidgets('chat bubbles', (tester) async {
    await loadPreviewFonts();
    await tester.binding.setSurfaceSize(const Size(390, 700));
    tester.view.physicalSize = const Size(390 * 3, 700);
    tester.view.devicePixelRatio = 3.0;
    await tester.pumpWidget(_app(Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Bubble(m: msg(41, 'ممكن نبدأ بالتفاضل؟'), mine: true, showName: false, readUpTo: 40, onLong: () {}),
          Bubble(m: msg(42, 'تمام، نبدأ بقاعدة السلسلة'), mine: true, showName: false, readUpTo: 42, onLong: () {}),
          Bubble(m: msg(43, 'أنا معايا ملاحظات الدرس'), mine: false, showName: false, onLong: () {}),
          Bubble(m: msg(44, 'هو الدرس ده عليه امتحان؟'), mine: false, showName: true, onLong: () {}),
        ])),
      ),
    )));
    await tester.pumpAndSettle();
    await _shot(tester, '/downloads/bubbles.png');
    expect(1, 1);
  });

  testWidgets('chats tabs', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(390 * 3, 420);
    tester.view.devicePixelRatio = 3.0;
    await tester.pumpWidget(_app(const ChatsTab2()));
    await tester.pumpAndSettle();
    await _shot(tester, '/downloads/chats_tabs.png');
    expect(1, 1);
  });
}
