import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

/// الشكل القديم بالحسابات القديمة، عشان المقارنة تبقى بنفس الصورة ونفس الحجم.
class OldDairaAvatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;
  const OldDairaAvatar({super.key, this.photo, required this.name, this.size = 95});
  @override
  Widget build(BuildContext context) {
    final dotR = size * 0.08;
    final midR = size / 2 + size * 0.042 + dotR;
    final box = 2 * (midR + dotR) + 8;
    return SizedBox(width: box, height: box, child: Stack(alignment: Alignment.center, children: [
      Positioned.fill(child: CustomPaint(painter: _OldRing(midR: midR, dotR: dotR))),
      Avatar(photo: photo, name: name, size: size),
    ]));
  }
}

class _OldRing extends CustomPainter {
  final double midR;
  final double dotR;
  _OldRing({required this.midR, required this.dotR});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final half = math.asin(dotR / midR) + 0.068;
    canvas.drawArc(Rect.fromCircle(center: c, radius: midR), -math.pi / 4 + half, 2 * math.pi - 2 * half, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..color = kCream);
    const d = 0.7071;
    canvas.drawCircle(c + Offset(midR * d, -midR * d), dotR, Paint()..color = kPink);
  }
  @override
  bool shouldRepaint(covariant _OldRing old) => false;
}

void main() {
  testWidgets('avatar ring before and after', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 1500);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    ui.Image? img;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(Uint8List.fromList(File('/tmp/sq.png').readAsBytesSync()));
      img = (await codec.getNextFrame()).image;
    });
    SignedImage.debugBuilder = (path, fit) => RawImage(image: img, fit: BoxFit.cover);

    Widget row(String label, bool old, double size) => Padding(
          padding: const EdgeInsets.all(10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 6),
            old
                ? OldDairaAvatar(photo: null, name: 'ع', size: size)
                : DairaAvatar(photo: null, name: 'ع', size: size),
          ]),
        );

    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            backgroundColor: kBgDark,
            body: SafeArea(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  row('قبل · 95', true, 95),
                  row('قبل · 44', true, 44),
                ]),
                const SizedBox(height: 18),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  row('بعد · 95', false, 95),
                  row('بعد · 44', false, 44),
                ]),
              ]),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 3);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/avatar_ring.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('/downloads/avatar_ring.png').existsSync(), true);
  });
}
