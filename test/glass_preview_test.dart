import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/chat.dart' show ChatWallpaper;
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

Widget row(String title, String sub, IconData icon) => Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: kPrimary.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 20, color: kSlate),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA3B2))),
      ])),
      const Icon(Icons.chevron_left, size: 18, color: Color(0xFF9AA3B2)),
    ]);

void main() {
  testWidgets('glass preview', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1170, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: Scaffold(
            body: ChatWallpaper(
              study: true,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Stack(children: [
                  ListView(padding: const EdgeInsets.fromLTRB(14, 60, 14, 130), children: [
                    GlassPanel(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('أقرب حاجة ليك', style: TextStyle(fontSize: 13, color: Color(0xFF9AA3B2))),
                        const SizedBox(height: 10),
                        row('ملعب ستاد المحلة', 'متاح ٧ لـ ١١ بالليل', Icons.sports_soccer),
                        const SizedBox(height: 10),
                        row('مذاكرة جماعية', '٦ أشخاص في المكتبة', Icons.menu_book_outlined),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    GlassPanel(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('مساعد دايرة', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        const Text('تحب أراجع معاك التفاضل النهاردة؟', style: TextStyle(fontSize: 13, height: 1.5)),
                      ]),
                    ),
                  ]),
                  Positioned(
                    left: 14, right: 14, bottom: 86,
                    child: GlassPanel(
                      radius: 18,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Container(
                          width: 34, height: 34,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_upward_rounded, size: 18, color: Color(0xFF11161F)),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(child: Text('اكتب رسالة...', style: TextStyle(fontSize: 15, color: Color(0xFF9AA3B2)))),
                        const SizedBox(width: 6),
                        const Icon(Icons.attach_file_rounded, size: 20, color: Color(0xFF9AA3B2)),
                      ]),
                    ),
                  ),
                  Positioned(
                    left: 10, right: 10, bottom: 10,
                    child: GlassPanel(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                        for (final e in [
                          (Icons.home_rounded, 'الرئيسية', true),
                          (Icons.chat_bubble_outline_rounded, 'الشات', false),
                          (Icons.groups_2_outlined, 'الجروبات', false),
                          (Icons.menu_book_outlined, 'المذاكرة', false),
                          (Icons.more_horiz_rounded, 'المزيد', false),
                        ])
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(e.$1, size: 22, color: e.$3 ? kSlate : const Color(0xFF9AA3B2)),
                            const SizedBox(height: 3),
                            Text(e.$2, style: TextStyle(fontSize: 10.5, color: e.$3 ? kSlate : const Color(0xFF9AA3B2))),
                          ]),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/glass_preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
