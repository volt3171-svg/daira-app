import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/voice_live.dart';
import '_harness.dart';

const List<VoicePerson> _people = [
  VoicePerson(name: 'أحمد', speaking: true, host: true),
  VoicePerson(name: 'ABDO', muted: true, me: true),
  VoicePerson(name: 'سارة', raised: true),
  VoicePerson(name: 'كريم'),
  VoicePerson(name: 'مي'),
  VoicePerson(name: 'يوسف'),
  VoicePerson(name: 'هدى'),
  VoicePerson(name: 'عمر'),
  VoicePerson(name: 'ليلى'),
  VoicePerson(name: 'نور'),
  VoicePerson(name: 'مازن'),
  VoicePerson(name: 'سلمى'),
];

Widget _app() {
  final view = const VoiceRoomView(
    name: 'غرفة مذاكرة · فيزياء ٢',
    studied: Duration(minutes: 42),
    people: _people,
    muted: true,
    chatUnread: 3,
    pinned: 'سارة: حد يعرف حل التمرين ٣؟',
    pinnedBy: 'سارة',
  );
  final scaffold = Scaffold(body: view);
  final material = MaterialApp(debugShowCheckedModeBanner: false, theme: harnessTheme(brightness: Brightness.light), home: scaffold,
    locale: const Locale('ar'), supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate]);
  final dir = Directionality(textDirection: TextDirection.rtl, child: material);
  final s = AppState();
  s.me = {'id': 'me', 'name': 'ABDO'};
  return ChangeNotifierProvider<AppState>.value(value: s, child: dir);
}

Future<void> _shot(WidgetTester tester, Size size, String path) async {
  tester.view.physicalSize = Size(size.width * 2, size.height * 2);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: _app()));
  await tester.pump(const Duration(milliseconds: 400));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final im = await b.toImage(pixelRatio: 2.0);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('voice room built', (tester) async {
    await loadPreviewFonts();
    addTearDown(tester.view.reset);
    gGlass.value = true;
    await _shot(tester, const Size(390, 844), '/downloads/light_room_390.png');
    await _shot(tester, const Size(360, 760), '/downloads/light_room_360.png');
    gGlass.value = false;
  });
}
