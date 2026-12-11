import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const _bg = Color(0xFF070B0D);
const _bubble = Color(0xFF13201B);
const _ink = Color(0xFFF4FBF7);
const _mint = Color(0xFF1FA37B);
const _mintLite = Color(0xFF4FD1A5);
const _gold = Color(0xFFE0A63C);
const _rose = Color(0xFFE2708A);
const _hint = Color(0xFF9AA0A6);

class _Icon extends CustomPainter {
  final int i;
  final Color c;
  _Icon(this.i, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 24.0;
    canvas.scale(k);
    final f = Paint()..style = PaintingStyle.fill..color = c..isAntiAlias = true;
    final st = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..color = c;
    switch (i) {
      case 0: // لمبة
        canvas.drawPath(Path()
          ..moveTo(12, 3)..quadraticBezierTo(19.6, 5, 17.4, 12.2)
          ..quadraticBezierTo(16.4, 15, 14.4, 16)..lineTo(9.6, 16)
          ..quadraticBezierTo(7.6, 15, 6.6, 12.2)..quadraticBezierTo(4.4, 5, 12, 3), f);
        canvas.drawRRect(RRect.fromLTRBR(9.6, 17, 14.4, 20.6, const Radius.circular(1.4)), f);
        break;
      case 1: // علامة سؤال
        st..strokeWidth = 2.6;
        canvas.drawArc(Rect.fromCircle(center: const Offset(12, 9), radius: 5), math.pi, math.pi * 1.6, false, st);
        canvas.drawLine(const Offset(12, 14), const Offset(12, 16.6), st);
        canvas.drawCircle(const Offset(12, 20), 1.5, f);
        break;
      case 2: // ورقة تقويم
        canvas.drawRRect(RRect.fromLTRBR(4, 6, 20, 21, const Radius.circular(3)), f);
        final cut = Paint()..blendMode = BlendMode.clear;
        canvas.drawRect(const Rect.fromLTWH(4, 6, 16, 4), cut);
        final f2 = Paint()..color = _bg;
        for (var x = 7.0; x < 19; x += 4) { canvas.drawCircle(Offset(x, 14), 1.1, f2); canvas.drawCircle(Offset(x, 18), 1.1, f2); }
        break;
      case 3: // لهب
        canvas.drawPath(Path()
          ..moveTo(12.2, 2.6)
          ..cubicTo(15.6, 7.2, 19.6, 9.6, 19, 14.2)
          ..cubicTo(18.4, 19.2, 15.2, 21.4, 12, 21.4)
          ..cubicTo(8.6, 21.4, 5.2, 19, 5, 14.2)
          ..cubicTo(4.8, 10.4, 7.4, 8.6, 9, 5.6)
          ..cubicTo(9.8, 8.4, 10.6, 9.6, 11.6, 10.4)
          ..cubicTo(12.4, 8.2, 12.2, 5.2, 12.2, 2.6)..close(), f);
        break;
      case 4: // هلال
        final a = Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9));
        final b = Path()..addOval(Rect.fromCircle(center: const Offset(15.4, 9.4), radius: 8));
        canvas.drawPath(Path.combine(PathOperation.difference, a, b), f);
        break;
      case 5: // قهوة
        st..strokeWidth = 2.4;
        canvas.drawRRect(RRect.fromLTRBR(4.6, 9, 15.4, 19.4, const Radius.circular(3)), st);
        canvas.drawArc(Rect.fromCircle(center: const Offset(16.6, 14.2), radius: 3.2), -1.35, 2.7, false, st);
        canvas.drawLine(const Offset(7.6, 6.6), const Offset(7.6, 4.4), st);
        canvas.drawLine(const Offset(11.8, 6.6), const Offset(11.8, 4.4), st);
        break;
      case 6: // ساعة
        st..strokeWidth = 2.2;
        canvas.drawCircle(const Offset(12, 12), 8.4, st);
        canvas.drawLine(const Offset(12, 7.6), const Offset(12, 12), st);
        canvas.drawLine(const Offset(12, 12), const Offset(15.4, 14), st);
        break;
      case 7: // صح
        canvas.drawCircle(const Offset(12, 12), 9, f);
        st..strokeWidth = 2.6..color = _bg;
        canvas.drawPath(Path()..moveTo(7.6, 12.4)..lineTo(10.6, 15.4)..lineTo(16.6, 9), st);
        break;
      case 8: // كتب
        canvas.drawRRect(RRect.fromLTRBR(5, 14, 19, 17.5, const Radius.circular(1.4)), f);
        canvas.drawRRect(RRect.fromLTRBR(6, 10, 18, 13.2, const Radius.circular(1.4)), f);
        canvas.drawRRect(RRect.fromLTRBR(7.5, 6, 16.5, 9.2, const Radius.circular(1.4)), f);
        break;
      case 9: // وش تعبان
        canvas.drawCircle(const Offset(12, 12), 9, f);
        final d = Paint()..color = _bg;
        canvas.drawLine(const Offset(8, 9.6), const Offset(10.6, 10.6), Paint()..color = _bg..strokeWidth = 1.6..strokeCap = StrokeCap.round);
        canvas.drawLine(const Offset(16, 9.6), const Offset(13.4, 10.6), Paint()..color = _bg..strokeWidth = 1.6..strokeCap = StrokeCap.round);
        canvas.drawArc(Rect.fromCircle(center: const Offset(12, 17.4), radius: 4), math.pi * 1.15, math.pi * 0.7, false, Paint()..color = _bg..style = PaintingStyle.stroke..strokeWidth = 1.8);
        canvas.drawCircle(const Offset(12, 13.4), 1.3, d);
        break;
      case 10: // نجمة
        final p = Path();
        for (var k2 = 0; k2 < 10; k2++) {
          final r = k2.isEven ? 9.5 : 4.2;
          final a2 = -math.pi / 2 + k2 * math.pi / 5;
          final o = Offset(12 + r * math.cos(a2), 12 + r * math.sin(a2));
          k2 == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(p..close(), f);
        break;
      default: // كأس
        canvas.drawRRect(RRect.fromLTRBR(8, 3, 16, 13, const Radius.circular(1.6)), f);
        canvas.drawPath(Path()..moveTo(8, 6)..quadraticBezierTo(3.6, 6, 4.4, 9.6)..quadraticBezierTo(5.4, 12, 8, 11.4)..close(), f);
        canvas.drawPath(Path()..moveTo(16, 6)..quadraticBezierTo(20.4, 6, 19.6, 9.6)..quadraticBezierTo(18.6, 12, 16, 11.4)..close(), f);
        canvas.drawRect(const Rect.fromLTWH(11, 13, 2, 4), f);
        canvas.drawRRect(RRect.fromLTRBR(7.6, 17, 16.4, 20, const Radius.circular(1.2)), f);
        break;
    }
  }
  @override
  bool shouldRepaint(covariant _Icon o) => o.i != i || o.c != c;
}

class Sticker extends StatelessWidget {
  final int icon;
  final String text;
  final Color tint;
  final Color iconColor;
  const Sticker({super.key, required this.icon, required this.text, required this.tint, required this.iconColor});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100, height: 100,
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(26)),
      padding: const EdgeInsets.fromLTRB(6, 9, 6, 7),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(width: 34, height: 34, child: CustomPaint(painter: _Icon(icon, iconColor))),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, maxLines: 2,
          style: const TextStyle(fontSize: 12, height: 1.15, fontWeight: FontWeight.w800, color: _ink)),
      ]),
    );
  }
}

void main() {
  testWidgets('stickers', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(360, 660);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    const data = <List<Object>>[
      [0, 'خلاص حفظت', 0],
      [1, 'مش فاهم حاجة', 1],
      [2, 'امتحان بكرة', 2],
      [3, 'يلا بينا', 0],
      [4, 'نام شوية', 2],
      [5, 'قهوة تاني', 1],
      [6, '٥ دقايق واجي', 0],
      [7, 'حليتها', 1],
      [8, 'ورايا كتير', 2],
      [9, 'أنا تعبان', 1],
      [10, 'تمام كده', 0],
      [11, 'نجحت', 2],
    ];
    final tints = [const Color(0xFF17251F), const Color(0xFF241F17), const Color(0xFF1B2230)];
    final icons = [_mintLite, _gold, _gold, _mintLite, _gold, _gold, _mintLite, _mintLite, _mintLite, _rose, _mintLite, _gold];
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: Directionality(textDirection: TextDirection.rtl, child: DefaultTextStyle(
        style: const TextStyle(fontFamily: 'Noto Sans Arabic', fontFamilyFallback: ['Noto Sans'], color: _ink),
        child: ColoredBox(color: _bg, child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ستيكرات دايرة — مقترحات', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            const Text('كل واحد بالحجم اللي هيبان بيه في الشات', style: TextStyle(fontSize: 10.5, color: _hint)),
            const SizedBox(height: 12),
            Expanded(child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 10, crossAxisSpacing: 10,
              childAspectRatio: 0.80,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < data.length; i++)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: _bubble, borderRadius: BorderRadius.circular(20)),
                      child: Sticker(icon: data[i][0] as int, text: data[i][1] as String,
                        tint: tints[data[i][2] as int], iconColor: icons[data[i][0] as int]),
                    ),
                  ),
              ],
            )),
          ]),
        )),
      )),
    ));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/sticker_sheet.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
