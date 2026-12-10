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
  GlassTabItem(icon: Icons.more_horiz_rounded, activeIcon: Icons.more_horiz_rounded, label: 'المزيد'),
];

Widget homePanel() => ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(children: [
        ChatWallpaper(study: true, child: Directionality(
          textDirection: TextDirection.rtl,
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 40, 12, 0), children: [
            for (final t in [
              ('أقرب حاجة ليك', 'ملعب ستاد المحلة · متاح ٧ لـ ١١'),
              ('مذاكرة جماعية', '٦ أشخاص في المكتبة'),
              ('مساعد دايرة', 'تحب أراجع معاك التفاضل النهاردة؟'),
              ('إعلان', 'مباراة بكرة الساعة ٦'),
              ('ناس قريبة منك', '٣ أشخاص جدد'),
              ('أماكن مفتوحة', 'كافيه النيل · مفتوح دلوقتي'),
              ('تحدي اليوم', 'أول ٣ يحلوا بيكسبوا نقاط'),
              ('حجوزاتي', 'حجز بكرة ٧ مساءً'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFF1B2029), borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.$1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(t.$2, style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA3B2))),
                  ]),
                ),
              ),
          ]),
        )),
        Positioned(left: 0, right: 0, bottom: 0, child: GlassTabBar(items: tabs, index: 0, onSelect: (_) {})),
      ]),
    );

Widget morePanel() => ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(children: [
        ChatWallpaper(study: true, child: Directionality(
          textDirection: TextDirection.rtl,
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 40, 12, 0), children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 14, top: 6),
              child: Text('المزيد', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            Container(
              decoration: BoxDecoration(color: const Color(0xFF1B2029), borderRadius: BorderRadius.circular(16)),
              child: Column(children: const [
                GlassMoreRow(icon: Icons.person_outline, label: 'البروفايل', badge: 2),
                GlassMoreRow(icon: Icons.place_outlined, label: 'أماكني'),
                GlassMoreRow(icon: Icons.event_outlined, label: 'حجوزاتي'),
                GlassMoreRow(icon: Icons.workspace_premium_outlined, label: 'دايرة بلس'),
                GlassMoreRow(icon: Icons.settings_outlined, label: 'الإعدادات'),
                GlassMoreRow(icon: Icons.storefront_outlined, label: 'المتجر', enabled: false),
                GlassMoreRow(icon: Icons.help_outline, label: 'المساعدة'),
              ]),
            ),
          ]),
        )),
        Positioned(left: 0, right: 0, bottom: 0, child: GlassTabBar(items: tabs, index: 4, onSelect: (_) {})),
      ]),
    );

void main() {
  testWidgets('glass tab bar + more list', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(820 * 3, 880 * 3);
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
            backgroundColor: const Color(0xFF0B0E13),
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: homePanel()),
                const SizedBox(width: 12),
                Expanded(child: morePanel()),
              ]),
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
      File('/downloads/tabbar_preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
