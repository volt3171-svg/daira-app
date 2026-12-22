// مقارنة خطوط الإنجليزي: ٤ اختيارات على مقاس التطبيق الحقيقي.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

Future<void> _loadLatin() async {
  for (final e in {
    'Inter': ['/tmp/fonts/inter.ttf'],
    'Jakarta': ['/tmp/fonts/jakarta.ttf'],
    'Manrope': ['/tmp/fonts/manrope.ttf'],
    'Poppins': ['/tmp/fonts/Poppins-Regular.ttf', '/tmp/fonts/Poppins-ExtraBold.ttf'],
  }.entries) {
    final l = FontLoader(e.key);
    for (final f in e.value) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

const _bg = Color(0xFF0B1220);
const _card = Color(0xFF111A2B);
const _ink = Color(0xFFE9EDF3);
const _dim = Color(0xFF94A3B8);

class _Opt {
  final int n;
  final String label;
  final String family;
  final double? wght;
  final String heading;
  final String body;
  const _Opt(this.n, this.label, this.family, this.wght, this.heading, this.body);
}

const _opts = [
  _Opt(1, 'Inter', 'Inter', 800, 'Community', 'Join the conversation with your friends and share what you are working on.'),
  _Opt(2, 'Plus Jakarta Sans', 'Jakarta', 800, 'Community', 'Join the conversation with your friends and share what you are working on.'),
  _Opt(3, 'Manrope', 'Manrope', 800, 'Community', 'Join the conversation with your friends and share what you are working on.'),
  _Opt(4, 'Poppins', 'Poppins', null, 'Community', 'Join the conversation with your friends and share what you are working on.'),
];

TextStyle _st(_Opt o, double size, FontWeight w) => TextStyle(
      fontFamily: o.family,
      fontFamilyFallback: const ['Noto Sans'],
      fontSize: size,
      fontWeight: w,
      height: 1.25,
      color: _ink,
      fontVariations: o.wght == null ? null : [FontVariation('wght', o.wght!)],
    );

Widget _panel(_Opt o) => Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(
            width: 22, height: 22, alignment: Alignment.center,
            decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(7)),
            child: Text('${o.n}', style: const TextStyle(fontFamily: 'Noto Sans', fontSize: 13, fontWeight: FontWeight.w700, color: _bg, height: 1)),
          ),
          const SizedBox(width: 9),
          Text(o.label, style: const TextStyle(fontFamily: 'Noto Sans', fontSize: 13, color: _dim)),
        ]),
        const SizedBox(height: 16),
        // صف الاسم زي شاشة الحساب: 23 ووزن 800 والشارة على الشمال
        Row(children: [
          nameWithBadge('ABDO AHMED', kind: 'verified', badge: 17,
              style: _st(o, 23, FontWeight.w800).copyWith(color: _ink)),
        ]),
        const SizedBox(height: 16),
        Text(o.heading, style: _st(o, 18, FontWeight.w800)),
        const SizedBox(height: 6),
        Text(o.body, style: _st(o, 14.5, FontWeight.w400).copyWith(color: const Color(0xFFC7D0DE))),
      ]),
    );

void main() {
  testWidgets('en font options', (tester) async {
    await loadPreviewFonts();
    await _loadLatin();
    tester.view.physicalSize = const Size(360, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 360, child: ColoredBox(
          color: _bg,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 2),
              child: Text('خطوط الإنجليزي', style: TextStyle(fontFamily: 'Noto Sans Arabic', fontSize: 15, color: _dim)),
            ),
            for (final o in _opts) _panel(o),
          ]),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 3.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/en_fonts.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });
  });
}
