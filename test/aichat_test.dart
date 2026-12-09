import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/chat.dart' show ChatWallpaper;
import '_harness.dart';

Widget bubble(String text, {required bool mine, bool last = true, String time = '12:34 م'}) {
  return Align(
    alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
    child: Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      constraints: const BoxConstraints(maxWidth: 300),
      decoration: BoxDecoration(
        color: mine ? kPrimary : Colors.white.withValues(alpha: 0.04),
        border: mine ? null : Border.all(color: Colors.white.withValues(alpha: 0.07)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18), topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 6), bottomRight: Radius.circular(mine ? 6 : 18),
        ),
      ),
      child: Text(text, style: TextStyle(fontSize: 14.5, height: 1.6, color: mine ? Colors.white : null)),
    ),
  );
}

Widget meta(String label, {bool mine = false, bool read = true}) => Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8A93A6))),
        if (mine) Padding(padding: const EdgeInsets.only(left: 4),
          child: Icon(read ? Icons.done_all_rounded : Icons.done_rounded, size: 13, color: const Color(0xFF8A93A6))),
      ]),
    );

void main() {
  testWidgets('ai chat bubbles', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392 * 3.0, 620 * 3.0);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final rows = <Widget>[
      bubble('عايز أذاكر الفيزياء بكرة، أبدأ منين؟', mine: true, last: false),
      bubble('ومحتاج ألخص الفصل التالت', mine: true),
      Padding(padding: const EdgeInsets.only(top: 5), child: Align(alignment: AlignmentDirectional.centerEnd, child: meta('12:34 م', mine: true))),
      bubble('ابدأ بالقوانين الأساسية في أول الفصل، وبعدها حل مسألتين على كل قانون. لو حابب أعملك خطة على ٣ أيام أقولهالي.', mine: false),
      Padding(padding: const EdgeInsets.only(top: 5), child: Align(alignment: AlignmentDirectional.centerStart, child: meta('مساعد دايرة · 12:35 م'))),
      bubble('تمام، اعملي خطة ٣ أيام', mine: true),
      Padding(padding: const EdgeInsets.only(top: 5), child: Align(alignment: AlignmentDirectional.centerEnd, child: meta('12:36 م', mine: true))),
      bubble('يوم ١: القوانين و٤ مسائل. يوم ٢: أسئلة الامتحانات. يوم ٣: مراجعة سريعة وملخص.', mine: false),
      Padding(padding: const EdgeInsets.only(top: 5), child: Align(alignment: AlignmentDirectional.centerStart, child: meta('مساعد دايرة · 12:36 م'))),
    ];
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        home: Scaffold(
          backgroundColor: const Color(0xFF0E1116),
          appBar: AppBar(title: const Text('مساعد دايرة')),
          body: ChatWallpaper(study: true, child: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 12), children: rows),
          )),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await t.runAsync(() async {
      final im = await b.toImage(pixelRatio: 2);
      final by = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/ai_bubbles.png').writeAsBytesSync(by!.buffer.asUint8List());
    });
  });
}
