import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/voice_live.dart';
import 'package:app/screens/voice_sheets.dart';
import 'package:flutter/services.dart';
import '_harness.dart';

const _people = [
  VoicePerson(name: 'عبده', speaking: true, host: true, me: true),
  VoicePerson(name: 'سارة', muted: true),
  VoicePerson(name: 'كريم'),
  VoicePerson(name: 'منى'),
  VoicePerson(name: 'يوسف'),
  VoicePerson(name: 'هدى'),
];

const _notes = [
  {'id': 1, 'name': 'سارة', 'body': 'هنبدأ من التمرين التالت', 'time': '١٠:٣١', 'user_id': 'a'},
  {'id': 2, 'name': 'كريم', 'body': 'استنوا عليا دقيقتين', 'time': '١٠:٣٣', 'user_id': 'b'},
  {'id': 3, 'name': 'عبده', 'body': 'تمام، أنا فاتح الكتاب', 'time': '١٠:٣٥', 'user_id': 'me'},
  {'id': 4, 'name': 'منى', 'body': 'السرعة دي مش مفهومة، ممكن تعيد؟', 'time': '١٠:٣٨', 'user_id': 'c'},
];

const _members = [
  {'name': 'عبده', 'host': true},
  {'name': 'سارة', 'host': false},
  {'name': 'كريم', 'host': false},
  {'name': 'منى', 'host': false},
];

Widget _app(Widget sheet) {
  final view = const VoiceRoomView(
    name: 'غرفة مذاكرة · فيزياء ٢',
    studied: Duration(minutes: 42),
    people: _people,
    muted: false,
    chatUnread: 4,
    pinned: 'سارة: حد يعرف حل التمرين ٣؟',
    pinnedBy: 'سارة',
  );
  final material = MaterialApp(debugShowCheckedModeBanner: false, theme: harnessTheme(brightness: Brightness.light),
    home: Scaffold(body: Stack(children: [
      view,
      const Positioned.fill(child: ColoredBox(color: Color(0x8C000000))),
      Align(alignment: Alignment.bottomCenter, child: sheet),
    ])),
    locale: const Locale('ar'), supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate]);
  final s = AppState();
  s.me = {'id': 'me', 'name': 'عبده'};
  return ChangeNotifierProvider<AppState>.value(value: s,
    child: Directionality(textDirection: TextDirection.rtl, child: material));
}

/// معاينة الأيقونة العايمة: نفس الشكل اللي الخدمة بترسمه بالكود على أندرويد.
Widget _bubblePreview() {
  return Directionality(textDirection: TextDirection.rtl, child: Container(
    color: const Color(0xFF0B0F16),
    child: Stack(children: [
      Positioned.fill(child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF141B27), Color(0xFF0B0F16)])))),
      // خلفية موبايل تقريبية: صفوف أيقونات
      Padding(padding: const EdgeInsets.fromLTRB(28, 120, 28, 0), child: Wrap(spacing: 34, runSpacing: 34, children: [
        for (var i = 0; i < 12; i++) Container(width: 52, height: 52,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Colors.white.withValues(alpha: 0.06))),
      ])),
      Positioned(left: 0, top: 430, child: Container(width: 230, height: 190,
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF2E7D6B), Color(0xFF6B4E8F)])))), 
      Positioned(left: 12, top: 470, child: Column(children: [
        Container(width: 60, height: 60, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x2EFFFFFF), Color(0x12FFFFFF)]),
            color: const Color(0x4D0B0F16),
            border: Border.all(color: const Color(0x3DFFFFFF), width: 1.2)),
          child: const Icon(Icons.mic_rounded, size: 26, color: Color(0xFFF5EFDF))),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xE60F131C), borderRadius: BorderRadius.circular(10)),
          child: const Text('دوس تفتح الغرفة', style: TextStyle(fontFamily: kAppFont, fontSize: 11, color: Color(0xFFF5EFDF)))),
      ])),
      const Positioned(left: 0, right: 0, bottom: 40, child: Text('اضغط مطوّل على الأيقونة عشان تقفلها',
        textAlign: TextAlign.center, style: TextStyle(fontFamily: kAppFont, fontSize: 12, color: Color(0xFFC4C9D4)))),
    ]),
  ));
}

Future<void> _shot(WidgetTester tester, Widget w, String path, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = Size(size.width * 2, size.height * 2);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: w));
  await tester.pump(const Duration(milliseconds: 400));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final im = await b.toImage(pixelRatio: 2.0);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _loadEmoji() async {
  final data = File('/usr/lib/firefox-esr/fonts/TwemojiMozilla.ttf').readAsBytesSync();
  final l = FontLoader('EmojiPreview')..addFont(Future.value(ByteData.view(data.buffer)));
  await l.load();
}

void main() {
  testWidgets('voice sheets', (tester) async {
    await loadPreviewFonts();
    await _loadEmoji();
    addTearDown(tester.view.reset);
    gGlass.value = true;
    await _shot(tester, _app(const VoiceChatSheet(notes: _notes, onSend: _noopE)), '/downloads/light_sheet_sheet_chat.png');
    await _shot(tester, _app(const VoiceReactionsSheet(onPick: _noopE)), '/downloads/light_sheet_sheet_react.png');
    await _shot(tester, _app(const VoiceInviteSheet(code: 'Q7K2-9M', members: _members, onCopy: _noop)), '/downloads/light_sheet_sheet_invite.png');
    await _shot(tester, _app(const VoiceMenuSheet(name: 'غرفة مذاكرة · فيزياء ٢', subject: 'مراجعة الباب التاني',
      members: 4, minutes: 42, code: 'Q7K2-9M', onCopy: _noop, onLeave: _noop, onBubble: _noop)), '/downloads/light_sheet_sheet_menu.png');
    await _shot(tester, _bubblePreview(), '/downloads/light_sheet_bubble_preview.png');
    gGlass.value = false;
  });
}

void _noop() {}
void _noopE(String _) {}
