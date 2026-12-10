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

Widget panel(String n, int variant) => SizedBox(
      height: 150,
      child: Stack(children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(children: [
              Positioned.fill(child: ChatWallpaper(study: true, child: const SizedBox())),
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: GlassTabBar(items: tabs, index: 2, onSelect: (_) {}, lensVariant: variant),
              ),
            ]),
          ),
        ),
        PositionedDirectional(
          start: 12, top: 10,
          child: Container(
            width: 30, height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Color(0xCC0B0E13), shape: BoxShape.circle),
            child: Text(n, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ),
      ]),
    );

void main() {
  testWidgets('lens variants', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(404 * 3, 500 * 3);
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
              child: Column(children: [
                panel('١', 1),
                const SizedBox(height: 12),
                panel('٢', 2),
                const SizedBox(height: 12),
                panel('٣', 3),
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
      File('/downloads/lens_variants.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
