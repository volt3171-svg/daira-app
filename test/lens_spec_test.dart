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

class Host extends StatefulWidget {
  const Host({super.key});
  @override
  State<Host> createState() => HostState();
}

class HostState extends State<Host> {
  int i = 2;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0B0E13),
        body: Stack(children: [
          Positioned.fill(
            child: ListView(padding: const EdgeInsets.only(top: 30), children: [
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
            ]),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassTabBar(items: tabs, index: i, onSelect: (v) => setState(() => i = v), refraction: false),
          ),
        ]),
      );
}

void main() {
  testWidgets('مواصفة العدسة وهي مضغوطة', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
          home: const Host(),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> settle() async {
      for (var k = 0; k < 60; k++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    final cap0 = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final rest = tester.getRect(find.byKey(const ValueKey('barLens')));
    debugPrint('REST lens=${rest.width.toStringAsFixed(1)}x${rest.height.toStringAsFixed(1)} capsule=${cap0.width.toStringAsFixed(0)}x${cap0.height.toStringAsFixed(0)}');

    Future<void> measure(String label) {
      final lens = tester.getRect(find.byKey(const ValueKey('barLens')));
      final cap = tester.getRect(find.byKey(const ValueKey('barCapsule')));
      debugPrint('$label lens=${lens.width.toStringAsFixed(1)}x${lens.height.toStringAsFixed(1)} '
          'w/rest=${((lens.width / cap.width) / (rest.width / cap0.width)).toStringAsFixed(3)} '
          'h/rest=${((lens.height / cap.height) / (rest.height / cap0.height)).toStringAsFixed(3)} '
          'above=${(cap.top - lens.top).toStringAsFixed(2)} below=${(lens.bottom - cap.bottom).toStringAsFixed(2)} '
          'leftOut=${(cap.left - lens.left).toStringAsFixed(2)} rightOut=${(lens.right - cap.right).toStringAsFixed(2)}');
      return Future.value();
    }

    // ١) التاب الأول (أقصى اليمين) مضغوط على طرفه
    var g = await tester.startGesture(Offset(cap0.right - 8, cap0.center.dy));
    for (var k = 0; k < 22; k++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await measure('PRESS-FIRST');
    await shot('lens_press_first');
    await g.up();
    await settle();

    // ٢) التاب الأخير (أقصى الشمال) مضغوط على طرفه
    g = await tester.startGesture(Offset(cap0.left + 8, cap0.center.dy));
    for (var k = 0; k < 22; k++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await measure('PRESS-LAST');
    await shot('lens_press_last');
    await g.up();
    await settle();

    // ٣) نص السحب
    g = await tester.startGesture(Offset(cap0.center.dx + 60, cap0.center.dy));
    for (var k = 0; k < 10; k++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var k = 0; k < 8; k++) {
      await g.moveBy(const Offset(-14, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await measure('MID-DRAG');
    await shot('lens_mid_drag');
    await g.up();
    await settle();

    // ٤) حافة العدسة وهي بين تابين - القص بيقطع نص الكلمة
    g = await tester.startGesture(Offset(cap0.center.dx, cap0.center.dy));
    for (var k = 0; k < 10; k++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var k = 0; k < 6; k++) {
      await g.moveBy(const Offset(-6, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await measure('BOUNDARY');
    await shot('lens_split_boundary');
    await g.up();
    await settle();

    // ٥) بعد السيب على تاب طرفي
    await measure('AFTER-RELEASE');
    await shot('lens_after_release');
  });
}
