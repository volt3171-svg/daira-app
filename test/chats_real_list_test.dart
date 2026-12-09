import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chats_list.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('real chats list', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(392 * 2.0, 760 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now().toUtc();
    String ago(int m) => now.subtract(Duration(minutes: m)).toIso8601String();
    Map<String, dynamic> c(int id, String type, String name, String? other, String text, int minsAgo, {int unread = 0, String? image, String? sender}) => {
          'id': id, 'type': type, 'name': name, 'other_id': other, 'photo': null, 'kind': 'class', 'unread': unread,
          'last': text.isEmpty && image == null ? null : {'id': id, 'text': text, 'image': image, 'sender_name': sender, 'created_at': ago(minsAgo)},
        };
    final s = AppState();
    s.me = {'id': 'me', 'name': 'ABDO'};
    s.convs = [
      c(1, 'dm', 'مساعد دايرة', 'a11a50f0-0000-4000-8000-000000000001', 'جاهز أساعدك في مذاكرة النهارده', 600),
      c(2, 'dm', 'مريم أشرف', 'u2', 'تمام، هبعتلك الملخص بعد المحاضرة', 15, unread: 3),
      c(3, 'dm', 'كريم عادل', 'u3', '', 70, image: 'x.jpg', sender: 'ABDO'),
      c(4, 'dm', 'هدى مصطفى', 'u4', 'شكراً على الملاحظات', 1500, sender: 'ABDO'),
      c(5, 'dm', '', null, '', 0),
    ];
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false, theme: harnessTheme(), locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: const ChatsTab2(),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 1.5);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chats_real_list.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
