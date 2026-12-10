import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

const tabs = [
  GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
  GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'شات', badge: 3),
  GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'الكتاب'),
  GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: 'الكورة'),
  GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'البروفايل'),
];

Widget card(Color c, String t, String s) => Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF101828))),
        const SizedBox(height: 4),
        Text(s, style: const TextStyle(fontSize: 12.5, color: Color(0xFF344054))),
      ]),
);

Widget scene({required bool refraction}) => ChangeNotifierProvider<AppState>.value(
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
          backgroundColor: const Color(0xFF0B0E13),
          body: Stack(children: [
            Positioned.fill(
              child: ListView(padding: const EdgeInsets.only(top: 40), children: [
                card(const Color(0xFF7BD3B0), 'مباراة بكرة في الملعب', '٦ ضد ٦ · ٧ مساءً'),
                card(const Color(0xFFF2C879), 'مذاكرة رياضة ٢', 'مع أحمد ومصطفى'),
                card(const Color(0xFF9DB8F5), 'غرفة كورس الفيزيا', '١٤ واحد شغالين'),
                card(const Color(0xFFE79AB0), 'ورشة تصوير', 'السبت · ٥ مساءً'),
                card(const Color(0xFF8FD9C4), 'تحدي المشي', '١٢ ألف خطوة'),
                card(const Color(0xFFCBB6F0), 'شغل تطوعي', 'الجمعة ١٠ صباحاً'),
                card(const Color(0xFFF0D08A), 'دوري الكورة', 'الجولة الثالثة'),
                card(const Color(0xFF9DB8F5), 'كتب ترشحها', '٥ كتب'),
                card(const Color(0xFFE79AB0), 'قهوة الأحد', 'المقهى اللي فوق'),
                card(const Color(0xFF7BD3B0), 'ماتش الخميس', 'ملعب النادي'),
                card(const Color(0xFFF2C879), 'مراجعة عربي', 'مع سارة'),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GlassTabBar(items: tabs, index: 0, onSelect: (_) {}, refraction: refraction),
            ),
          ]),
        ),
      ),
    );

void main() {
  testWidgets('انكسار الحرف: شيدر شغال ومقارنة', (tester) async {
    await loadPreviewFonts();
    await GlassRim.ensure();
    debugPrint('shaderReady=${GlassRim.ready}');
    expect(GlassRim.ready, isTrue, reason: 'الشيدر اتحمّل');

    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    for (final on in [false, true]) {
      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: KeyedSubtree(key: ValueKey('scene_$on'), child: scene(refraction: on)),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      await shot(on ? 'glass_on' : 'glass_off');
      // سحب العدسة عشان الحرف يبان وهو متحرك
      final cap = tester.getRect(find.byKey(const ValueKey('barCapsule')));
      final g = await tester.startGesture(Offset(cap.center.dx - 100, cap.center.dy));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(-12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await shot(on ? 'glass_on_drag' : 'glass_off_drag');
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));
    }
  });
}
