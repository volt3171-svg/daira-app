import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/chat.dart' show ChatWallpaper;
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

/// A: بلور أقوى + شفافية أوضح + لمعة على الحد العلوي + حد أفتح
Widget glassA({required Widget child, double radius = 24}) => ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.9),
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.02)],
            ),
          ),
          child: child,
        ),
      ),
    );

/// B: بلور عميق + تعبئة بيضا خفيفة + حد 1px على الشمال فوق بس + توهج داخلي
Widget glassB({required Widget child, double radius = 24}) => ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 45, sigmaY: 45),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06), width: 1),
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Colors.white.withValues(alpha: 0.12), Colors.white.withValues(alpha: 0.04)],
            ),
            boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.07), blurRadius: 18, spreadRadius: -6)],
          ),
          child: child,
        ),
      ),
    );

Widget bar(List<(IconData, String, bool)> items) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        for (final e in items)
          Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(e.$1, size: 21, color: e.$3 ? kSlate : const Color(0xFF9AA3B2)),
            const SizedBox(height: 3),
            Text(e.$2, style: TextStyle(fontSize: 10, color: e.$3 ? kSlate : const Color(0xFF9AA3B2))),
          ]),
      ]),
    );

const items = [
  (Icons.home_rounded, 'الرئيسية', true),
  (Icons.chat_bubble_outline_rounded, 'الشات', false),
  (Icons.groups_2_outlined, 'الجروبات', false),
  (Icons.menu_book_outlined, 'المذاكرة', false),
  (Icons.more_horiz_rounded, 'المزيد', false),
];

Widget panel(String label, Widget Function(Widget child) glass) => Column(children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      Expanded(child: ClipRRect(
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
                ('شات الجروب', 'محمد: نلتقي بكرة ٦'),
                ('نقاطي', '١٢٤٠ نقطة'),
                ('مكتبة المذاكرة', 'ملخص التفاضل جاهز'),
                ('مباريات النهاردة', 'الأهلي × الزمالك ٨ مساءً'),
                ('أصدقاء', '٣ طلبات صداقة جديدة'),
                ('أماكن قريبة', '٥ أماكن على بعد كيلو'),
                ('حجوزاتي', 'حجز بكرة ٧ مساءً'),
                ('إعلانات', 'خصم على باقات المذاكرة'),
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
          Positioned(
            left: 10, right: 10, bottom: 10,
            child: glass(bar(items)),
          ),
        ]),
      )),
    ]);

void main() {
  testWidgets('glass bottom bar A vs B', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(800 * 3, 900 * 3);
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
                Expanded(child: panel('A', (c) => glassA(child: c))),
                const SizedBox(width: 12),
                Expanded(child: panel('B', (c) => glassB(child: c))),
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
      File('/downloads/glass_ab.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
