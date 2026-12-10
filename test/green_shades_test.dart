import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

final _markBytes = File('assets/assistant_avatar.png').readAsBytesSync();
ui.Image? markImg;

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
  await loader.load();
}

const shades = [Color(0xFF1FA37B), Color(0xFF158552), Color(0xFF4C8069)];
const names = ['١ · لون التطبيق الحالي ‎#1FA37B', '٢ · زمردي أغمق شوية', '٣ · أخضر هادي باهت'];

Widget _col(int i, bool zoom) => Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 62 * (zoom ? 2.2 : 1.0),
        height: 62 * (zoom ? 2.2 : 1.0),
        child: Center(
          child: Transform.scale(
            scale: zoom ? 2.2 : 1.0,
            child: JellyCubeFace(accent: shades[i]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: zoom ? 210 : 190,
        child: Text(names[i],
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: zoom ? 14.5 : 12, color: const Color(0xFFD7DEE6), fontWeight: FontWeight.w700)),
      ),
    ]);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Noto Sans', 'assets/fonts/NotoSans-Regular.ttf');
    await _loadFont('Noto Sans', 'assets/fonts/NotoSans-Bold.ttf');
    await _loadFont('Noto Sans Arabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await _loadFont('Noto Sans Arabic', 'assets/fonts/NotoSansArabic-Bold.ttf');
  });

  testWidgets('تلات درجات أخضر', (tester) async {
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(_markBytes);
      markImg = (await codec.getNextFrame()).image;
    });
    tester.view.physicalSize = const Size(820, 520);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Noto Sans', fontFamilyFallback: const ['Noto Sans Arabic']),
      home: Scaffold(
        backgroundColor: const Color(0xFF12181D),
        body: RepaintBoundary(
          key: const ValueKey('shot'),
          child: Container(
            color: const Color(0xFF12181D),
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 22),
            child: Column(children: [
              const Text('مربع المساعد · تلات درجات أخضر',
                  style: TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_col(2, true), _col(1, true), _col(0, true)]),
              const SizedBox(height: 22),
              const Divider(color: Color(0xFF2A3138)),
              const SizedBox(height: 6),
              const Text('بالمقاس الحقيقي ٦٢', style: TextStyle(fontSize: 12, color: Color(0xFF9AA3B2))),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_col(2, false), _col(1, false), _col(0, false)]),
            ]),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/green_shades.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
