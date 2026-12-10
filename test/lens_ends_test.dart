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
  testWidgets('العدسة بتقعد جوّه الكبسولة على الطرفين', (tester) async {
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

    // يسحب للطرف ويسيب، وبعدها يقيس المسافات
    Future<void> dragTo(double targetX, {String? shotName, String? midName}) async {
      final cap = tester.getRect(find.byKey(const ValueKey('barCapsule')));
      final g = await tester.startGesture(Offset(cap.center.dx, cap.center.dy));
      const steps = 12;
      for (var k = 1; k <= steps; k++) {
        final x = cap.center.dx + (targetX - cap.center.dx) * k / steps;
        await g.moveTo(Offset(x, cap.center.dy));
        await tester.pump(const Duration(milliseconds: 16));
      }
      if (midName != null) await shot(midName);
      await g.up();
      await settle();
      final lens = tester.getRect(find.byKey(const ValueKey('barLens')));
      final c2 = tester.getRect(find.byKey(const ValueKey('barCapsule')));
      debugPrint('$shotName lens=$lens capsule=$c2 left=${(lens.left - c2.left).toStringAsFixed(2)} '
          'right=${(c2.right - lens.right).toStringAsFixed(2)} top=${(lens.top - c2.top).toStringAsFixed(2)} '
          'bottom=${(c2.bottom - lens.bottom).toStringAsFixed(2)}');
      expect(lens.left, greaterThanOrEqualTo(c2.left + 3.5), reason: 'مسافة شمال');
      expect(lens.right, lessThanOrEqualTo(c2.right - 3.5), reason: 'مسافة يمين');
      expect(lens.top, greaterThanOrEqualTo(c2.top + 3.5), reason: 'مسافة فوق');
      expect(lens.bottom, lessThanOrEqualTo(c2.bottom - 3.5), reason: 'مسافة تحت');
      if (shotName != null) await shot(shotName);
    }

    // التاب الأخير (أقصى الشمال)
    await dragTo(tester.getRect(find.byKey(const ValueKey('barCapsule'))).left + 6,
        shotName: 'lens_end_left', midName: 'lens_mid_drag');
    // التاب الأول (أقصى اليمين)
    await dragTo(tester.getRect(find.byKey(const ValueKey('barCapsule'))).right - 6, shotName: 'lens_end_right');
  });
}
