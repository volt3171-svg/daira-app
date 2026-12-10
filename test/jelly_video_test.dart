import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
  await loader.load();
}

Widget _screen() => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Noto Sans', fontFamilyFallback: const ['Noto Sans Arabic']),
      home: Scaffold(
        backgroundColor: const Color(0xFF12181D),
        body: RepaintBoundary(
          key: const ValueKey('shot'),
          child: Container(
            color: const Color(0xFF12181D),
            child: Column(children: [
              Container(
                height: 76,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                color: const Color(0xFF1A1F28),
                child: Row(children: const [
                  SizedBox(width: 46, height: 46, child: Center(child: JellyMotion(size: 42, alive: true, child: JellyCubeFace(size: 42, accent: kAssistantCube)))),
                  SizedBox(width: 10),
                  Text('مساعد دايرة', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
              const Spacer(),
              SizedBox(
                width: 62 * 2.0, height: 62 * 2.0,
                child: Center(
                  child: Transform.scale(
                    scale: 2.0,
                    child: const JellyMotion(size: 62, demo: true, child: JellyCubeFace(size: 62, accent: kAssistantCube)),
                  ),
                ),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 26),
                child: Text('زر المساعد · حركة الجلي', style: TextStyle(fontSize: 18, color: Color(0xFFD7DEE6), fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      ),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Noto Sans', 'assets/fonts/NotoSans-Regular.ttf');
    await _loadFont('Noto Sans', 'assets/fonts/NotoSans-Bold.ttf');
    await _loadFont('Noto Sans Arabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await _loadFont('Noto Sans Arabic', 'assets/fonts/NotoSansArabic-Bold.ttf');
  });

  testWidgets('فريمات الزر النهائي', (tester) async {
    const fps = 25;
    const frames = 125;
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1;
    final dir = Directory('/tmp/jelly3')..createSync(recursive: true);
    await tester.pumpWidget(_screen());
    for (var i = 0; i < frames; i++) {
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/f_${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await tester.pump(const Duration(milliseconds: 1000 ~/ fps));
    }
  });
}
