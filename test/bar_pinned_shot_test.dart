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

const tabs = [
  GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
  GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'شات', badge: 3),
  GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'الكتاب'),
  GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: 'الكورة'),
  GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'البروفايل'),
];

Widget card(String title, String sub) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF1B2029), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF9AA3B2))),
      ]),
    );

void main() {
  testWidgets('bar pinned screenshots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392, 850);
    t.view.devicePixelRatio = 1.0;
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
            extendBody: true,
            backgroundColor: const Color(0xFF0B0E13),
            body: Stack(children: [
              Positioned.fill(child: ChatWallpaper(study: true, child: const SizedBox())),
              ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, GlassTabBar.contentPad),
                children: [
                  const Text('صباح الخير', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 12),
                  card('دايرتك دلوقتي', 'مفيش حد شغال دلوقتي'),
                  card('اسأل مساعد دايرة', 'لخّص درس، اسأل سؤال، أو اعمل خطة'),
                  card('غرفة مذاكرة', 'اقعد مع حد من سنتك'),
                  card('احجز كورة', 'ملاعب قريبة منك'),
                  card('يومك النهاردة', 'مفيش حاجة متحددة النهاردة'),
                  card('أقرب حاجة ليك', 'ملعب ستاد المحلة'),
                  card('مذاكرة جماعية', '٦ أشخاص في المكتبة'),
                  card('تحدي اليوم', 'أول ٣ يحلوا بيكسبوا نقاط'),
                  card('حجوزاتي', 'حجز بكرة ٧ مساءً'),
                  card('ناس قريبة منك', '٣ أشخاص جدد'),
                ],
              ),
            ]),
            bottomNavigationBar: GlassTabBar(items: tabs, index: 0, onSelect: (_) {}),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shot('pin_top');
    await t.drag(find.byType(ListView), const Offset(0, -620));
    await t.pumpAndSettle();
    await shot('pin_scrolled');
  });
}
