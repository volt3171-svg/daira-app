import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_claude_thinking.dart';
import '_harness.dart';

// اللون بيتحدد من الأمر: --dart-define=ACCENT=gold|orange
const _accentName = String.fromEnvironment('ACCENT', defaultValue: 'gold');
const _accent = _accentName == 'orange' ? Color(0xFFD97757) : Color(0xFFE0A63C);

const _cream = Color(0xFFF5EFE2);
const _bubbleOther = Color(0xFF1B2030);
const _muted = Color(0xFF9AA3B2);

Widget _bubble(String text, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 258),
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? _cream : _bubbleOther,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 6 : 18),
            bottomRight: Radius.circular(mine ? 18 : 6),
          ),
          border: mine ? null : Border.all(color: Colors.white.withValues(alpha: .07)),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: kAppFont,
            fontSize: 14.5,
            height: 1.5,
            color: mine ? const Color(0xFF161B26) : _cream,
          ),
        ),
      ),
    );

void main() {
  testWidgets('فيديو مؤشر التفكير', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2191);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final dir = Directory('/downloads/frames_$_accentName');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);

    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: DecoratedBox(
                decoration: const BoxDecoration(gradient: kAppBgGradient),
                child: SafeArea(
                  child: Column(
                    children: [
                      // هيدر المحادثة
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Row(
                          children: [
                            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: _muted),
                            const SizedBox(width: 12),
                            const CircleAvatar(radius: 18, backgroundColor: Color(0xFF2A3242),
                                child: Text('م', style: TextStyle(color: _cream, fontFamily: kAppFont))),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('مساعد دايرة', style: TextStyle(fontFamily: kAppFont, fontSize: 15, color: _cream, fontWeight: FontWeight.w700)),
                                Text('متصل', style: TextStyle(fontFamily: kAppFont, fontSize: 11, color: _muted)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.only(top: 8, bottom: 12),
                          children: [
                            _bubble('عايز ألخص درس الفيزياء قبل بكرة', mine: true),
                            _bubble('تمام، هبدأ معاك من أهم النقط. عندك كام ساعة؟', mine: false),
                            _bubble('ساعتين كده', mine: true),
                            const SizedBox(height: 6),
                            // الودجت جوه سياق المحادثة زي ما هيظهر فعليًا
                            Align(
                              alignment: Alignment.centerRight,
                              child: ClaudeThinkingIndicator(accentColor: _accent),
                            ),
                          ],
                        ),
                      ),
                      // مربع الكتابة
                      Container(
                        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B2030),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white.withValues(alpha: .08)),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.add_circle_outline, color: _muted, size: 22),
                            SizedBox(width: 12),
                            Expanded(child: Text('اكتب رسالة…', style: TextStyle(fontFamily: kAppFont, color: _muted, fontSize: 14))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));

    const fps = 24;
    const seconds = 7;
    final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final total = fps * seconds;
    for (var i = 0; i < total; i++) {
      await t.pump(const Duration(milliseconds: 1000 ~/ fps));
      await t.runAsync(() async {
        final img = await box.toImage(pixelRatio: 1080 / box.size.width);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/f_${i.toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
      });
    }
  }, timeout: const Timeout(Duration(seconds: 600)));
}
