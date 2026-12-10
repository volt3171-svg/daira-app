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

Widget _card(Color c, String title, String sub) => Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF101828))),
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(fontSize: 12.5, color: Color(0xFF344054))),
      ]),
);

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0E13),
      body: Stack(children: [
        Positioned.fill(
          child: ListView(padding: const EdgeInsets.only(top: 60, bottom: 0), children: [
            _card(const Color(0xFF7BD3B0), 'مباراة بكرة في الملعب', '٦ ضد ٦ · الساعة ٧ مساءً · المهندسين'),
            _card(const Color(0xFFF2C879), 'مذاكرة رياضة ٢', 'مع أحمد ومصطفى · الأربع · ٩ مساءً'),
            _card(const Color(0xFF9DB8F5), 'غرفة كورس الفيزيا', '١٤ واحد شغالين · امتحان قرب'),
            _card(const Color(0xFFE79AB0), 'ورشة تصوير', 'السبت · ٥ مساءً · وسط البلد'),
            _card(const Color(0xFF8FD9C4), 'تحدي المشي', '١٢ ألف خطوة · ٤ أيام ورا بعض'),
            _card(const Color(0xFFCBB6F0), 'شغل تطوعي', 'جمعية الرسالة · الجمعة ١٠ صباحاً'),
            _card(const Color(0xFFF0D08A), 'دوري الكورة', 'الجولة الثالثة · الأحد'),
            _card(const Color(0xFF9DB8F5), 'كتب ترشحها', '٥ كتب عن التصميم'),
            _card(const Color(0xFFE79AB0), 'قهوة الأحد', 'المقهى اللي في الدور الرابع'),
            _card(const Color(0xFF7BD3B0), 'ماتش الخميس', 'ملعب النادي · ٨ مساءً'),
            _card(const Color(0xFFF2C879), 'مراجعة عربي', 'مع سارة · أونلاين'),
            _card(const Color(0xFFCBB6F0), 'رحلة الإسكندرية', 'الجمعة الصبح · ٦ أفراد'),
            _card(const Color(0xFF8FD9C4), 'تسجيل كورس', 'الفيزياء ١٠١ · ٣ محاضرات'),
          ]),
        ),
        Positioned(right: 16, bottom: GlassTabBar.totalHeight + 6, child: const JellyMotion(size: 62, child: AssistantFace(size: 62))),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassTabBar(items: tabs, index: i, onSelect: (v) => setState(() => i = v)),
        ),
      ]),
    );
  }
}

void main() {
  testWidgets('bar glass frames', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = Directory('/tmp/bar1')..createSync(recursive: true);
    var n = 0;
    Future<void> wait() async {
      await tester.pump(const Duration(milliseconds: 14));
      await tester.pump(const Duration(milliseconds: 13));
      await tester.pump(const Duration(milliseconds: 13));
    }

    Future<void> shot() async {
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/f_${(n++).toString().padLeft(4, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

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
          home: const _Host(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // سكون
    for (var i = 0; i < 30; i++) {
      await shot();
      await wait();
    }
    // ضغط وسحب العدسة لغاية تاب ٢
    final capsule = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final start = Offset(capsule.center.dx - 90, capsule.center.dy);
    final g = await tester.startGesture(start);
    for (var i = 0; i < 12; i++) {
      await wait();
      await shot();
    }
    for (var i = 0; i < 14; i++) {
      await g.moveBy(const Offset(-11, 0));
      await wait();
      await shot();
    }
    await g.up();
    for (var i = 0; i < 26; i++) {
      await wait();
      await shot();
    }
    debugPrint('frames=$n lensAtEnd=${tester.getRect(find.byKey(const ValueKey('barLens')))}');
  });
}
