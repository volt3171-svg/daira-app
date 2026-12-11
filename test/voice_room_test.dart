import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/voice_live.dart';
import '_harness.dart';

const List<VoicePerson> _people = [
  VoicePerson(name: 'ABDO', speaking: true, muted: false, me: true),
  VoicePerson(name: 'مريم أشرف', speaking: false, muted: true),
  VoicePerson(name: 'كريم عادل', speaking: false, muted: false),
  VoicePerson(name: 'هدى مصطفى', speaking: false, muted: false),
];

Widget _app() {
  final view = VoiceRoomView(
    name: 'غرفة مذاكرة — abdo',
    subject: 'ميكانيكا — الفصل الرابع',
    studied: const Duration(minutes: 24, seconds: 15),
    people: _people,
    muted: false,
  );
  final scaffold = Scaffold(body: SafeArea(child: view));
  final material = MaterialApp(debugShowCheckedModeBanner: false, theme: harnessTheme(), home: scaffold);
  final dir = Directionality(textDirection: TextDirection.rtl, child: material);
  final s = AppState();
  s.me = {'id': 'me', 'name': 'ABDO'};
  return ChangeNotifierProvider<AppState>.value(value: s, child: dir);
}

void main() {
  testWidgets('voice room view', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: _app()));
    await tester.pump(const Duration(milliseconds: 300));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/voice_room_v2.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
  });

  testWidgets('voice room 320', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(640, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: _app()));
    await tester.pump(const Duration(milliseconds: 300));
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/voice_room_v2_320.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    gGlass.value = false;
  });
}
