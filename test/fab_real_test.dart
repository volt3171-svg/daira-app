import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chats_list.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

Map<String, dynamic> _c(int id, String type, String name, String? other, String text, int minsAgo, {int unread = 0, String? image, String? sender}) {
  final now = DateTime.now().toUtc();
  return {
    'id': id, 'type': type, 'name': name, 'other_id': other, 'photo': null, 'kind': 'class', 'unread': unread,
    'last': text.isEmpty && image == null ? null : {
      'id': id, 'text': text, 'image': image, 'sender_name': sender,
      'created_at': now.subtract(Duration(minutes: minsAgo)).toIso8601String(),
    },
  };
}

Future<void> _shot(WidgetTester tester, bool glass, String path) async {
  gGlass.value = glass;
  final s = AppState();
  s.me = {'id': 'me', 'name': 'ABDO'};
  s.convs = [
    _c(1, 'dm', 'مساعد دايرة', 'a11a50f0-0000-4000-8000-000000000001', 'جاهز أساعدك في مذاكرة النهارده', 600),
    _c(2, 'dm', 'مريم أشرف', 'u2', 'تمام، هبعتلك الملخص بعد المحاضرة', 15, unread: 3),
    _c(3, 'dm', 'كريم عادل', 'u3', '', 70, image: 'x.jpg', sender: 'ABDO'),
    _c(4, 'dm', 'هدى مصطفى', 'u4', 'شكراً على الملاحظات', 1500, sender: 'ABDO'),
    _c(5, 'dm', 'يوسف طارق', 'u5', 'نلتقي بكرة في المكتبة', 180),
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
  await tester.pump(const Duration(milliseconds: 400));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final im = await b.toImage(pixelRatio: 2.0);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('real chats fab glass vs normal', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360 * 2.0, 760 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await _shot(tester, true, '/downloads/fab_real_glass.png');
    await _shot(tester, false, '/downloads/fab_real_normal.png');
    gGlass.value = false;
  });
}
