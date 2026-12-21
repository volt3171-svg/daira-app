import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/calls.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

Future<void> shot(WidgetTester tester, String name, Widget child, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
    value: AppState(),
    child: RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  final bd = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final im = await bd.toImage(pixelRatio: 2);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('call screens', (tester) async {
    await loadPreviewFonts();
    addTearDown(tester.view.reset);
    const call = {'id': '11111111-1111-4111-8111-111111111111', 'kind': 'voice', 'caller': 'a11a50f0-0000-4000-8000-000000000001', 'callee': '6ff27a5c-db4a-4097-9d21-f7b755aa7cbe', 'status': 'ringing', 'conv_id': 41};
    await shot(tester, 'call_ring', const IncomingCallScreen(call: call, previewName: 'ABDO AHMED'), const Size(390, 720));
    await shot(tester, 'call_active', const CallScreen(call: call, outgoing: true, preview: true), const Size(390, 720));
    await shot(tester, 'call_log', Scaffold(
      backgroundColor: const Color(0xFF0F1A20),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: const [
          CallLogCard(payload: {'kind': 'voice', 'status': 'ended', 'seconds': 252}, mine: false),
          SizedBox(height: 10),
          CallLogCard(payload: {'kind': 'video', 'status': 'ended', 'seconds': 44}, mine: true),
          SizedBox(height: 10),
          CallLogCard(payload: {'kind': 'voice', 'status': 'missed', 'seconds': 0}, mine: true),
          SizedBox(height: 10),
          CallLogCard(payload: {'kind': 'voice', 'status': 'declined', 'seconds': 0}, mine: false),
        ]),
      ),
    ), const Size(390, 400));
  });
}
