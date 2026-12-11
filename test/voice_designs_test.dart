import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/voice_live.dart';
import 'package:app/screens/voice_room_designs.dart';
import '_harness.dart';

const List<VoicePerson> _people = [
  VoicePerson(name: 'ABDO', speaking: true, me: true),
  VoicePerson(name: 'مريم أشرف', muted: true),
  VoicePerson(name: 'كريم عادل'),
  VoicePerson(name: 'هدى مصطفى'),
  VoicePerson(name: 'يوسف طارق'),
];

Widget _wrap(Widget view) {
  final scaffold = Scaffold(body: SafeArea(child: view));
  final material = MaterialApp(debugShowCheckedModeBanner: false, theme: harnessTheme(), home: scaffold);
  final dir = Directionality(textDirection: TextDirection.rtl, child: material);
  final s = AppState();
  s.me = {'id': 'me', 'name': 'ABDO'};
  return ChangeNotifierProvider<AppState>.value(value: s, child: dir);
}

Future<void> _shot(WidgetTester tester, Widget view, String path) async {
  await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: _wrap(view)));
  await tester.pump(const Duration(milliseconds: 400));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final im = await b.toImage(pixelRatio: 2.0);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('three voice directions', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    gGlass.value = true;
    const studied = Duration(minutes: 24, seconds: 15);
    await _shot(tester, const VoiceOrbitView(name: 'غرفة مذاكرة — abdo', subject: 'ميكانيكا — الفصل الرابع', studied: studied, people: _people), '/downloads/voice_a_orbit.png');
    await _shot(tester, const VoiceFocusView(name: 'غرفة مذاكرة — abdo', subject: 'ميكانيكا — الفصل الرابع', studied: studied, people: _people), '/downloads/voice_b_focus.png');
    await _shot(tester, const VoiceFloatView(name: 'غرفة مذاكرة — abdo', subject: 'ميكانيكا — الفصل الرابع', studied: studied, people: _people), '/downloads/voice_c_float.png');
    gGlass.value = false;
  });
}
