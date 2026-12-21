import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/chat.dart';
import '_harness.dart';

Map<String, dynamic> _msg(String name, String text, String t, {bool mine = false, String plan = 'free'}) => {
  'id': 1, 'text': text, 'created_at': DateTime.now().toUtc().toIso8601String(),
  'sender_id': mine ? 'me' : 'other', 'sender_name': name, 'sender_plan': plan,
};

Widget _screen(Brightness b, TextEditingController ctl) {
  final dark = b == Brightness.dark;
  return Builder(builder: (context) => Container(
    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: dark ? [const Color(0xFF101820), const Color(0xFF0B1116)] : [const Color(0xFFF7F4EE), const Color(0xFFEDE8DF)])),
    child: Stack(children: [
      Positioned(left: -120, top: 80, child: _blob(320, dark ? const Color(0x66475569) : const Color(0x40C9A063))),
      Positioned(right: -120, top: 300, child: _blob(300, dark ? const Color(0x5564748B) : const Color(0x3394A3B8))),
      SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 8), child: glassSurface(light: !dark, radius: 34,
          child: SizedBox(height: 68, child: Row(children: [
            const SizedBox(width: 6),
            SizedBox(width: 42, height: 42, child: Icon(Icons.chevron_right_rounded, size: 24, color: onGlass(context))),
            const SizedBox(width: 4),
            const Avatar(photo: null, name: 'momo', size: 44),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('momo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: onGlass(context))),
              Text('متصل الآن', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ])),
            const SizedBox(width: 6),
          ])))),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), children: [
          Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: dark ? const Color(0x2EFFFFFF) : const Color(0x1A334155)),
              child: const Text('النهارده', style: TextStyle(fontSize: 11.5)))),
          const SizedBox(height: 10),
          Bubble(m: _msg('momo', 'أهلا يا عبدو! جاهز نذاكر الفصل التالت النهارده؟', ''), mine: false, showName: false, onLong: () {}),
          Bubble(m: _msg('عبده', 'أكيد، أنا جاهز. هنبدأ بالمسائل؟', '', mine: true), mine: true, showName: false, onLong: () {}),
          Bubble(m: _msg('momo', 'تمام، نبدأ بالفصل التالت بعد المغرب.', ''), mine: false, showName: true, onLong: () {}),
        ])),
        ChatComposer(controller: ctl, sending: false, hint: 'اكتب رسالة…', onPick: () {}, onSend: () {}),
      ])),
    ]),
  ));
}

Widget _blob(double s, Color c) => Container(width: s, height: s,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)])));

void main() {
  testWidgets('real chat glass', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final ctl = TextEditingController();
    for (final b in [Brightness.dark, Brightness.light]) {
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: AppState(),
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: harnessTheme(brightness: b), home: Scaffold(body: _screen(b, ctl))),
        ),
      ));
      await tester.pumpAndSettle();
      final bd = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await tester.runAsync(() async {
        final im = await bd.toImage(pixelRatio: 1);
        final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/rc_${b == Brightness.dark ? 'dark' : 'light'}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
    expect(File('/downloads/rc_dark.png').existsSync(), true);
  });
}
