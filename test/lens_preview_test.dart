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

class Host extends StatefulWidget {
  const Host({super.key});
  @override
  State<Host> createState() => HostState();
}

class HostState extends State<Host> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 150,
        child: Stack(children: [
          Positioned.fill(child: ChatWallpaper(study: true, child: const SizedBox())),
          Positioned(left: 0, right: 0, bottom: 0,
            child: GlassTabBar(items: tabs, index: i, onSelect: (v) => setState(() => i = v))),
        ]),
      ),
    );
  }
}

void main() {
  testWidgets('lens states', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(404 * 3, 150 * 3);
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
            body: Padding(padding: const EdgeInsets.all(12), child: const Host()),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shot('lens_rest');

    final book = t.getCenter(find.text('الكتاب'));
    final g = await t.startGesture(book);
    for (var i = 0; i < 24; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await shot('lens_lifted');

    final bookC = t.getCenter(find.text('الكتاب'));
    final ballC = t.getCenter(find.text('الكورة'));
    await g.moveTo(Offset((bookC.dx + ballC.dx) / 2 + 18, bookC.dy));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await shot('lens_stretch');
    await g.moveTo(ballC);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await shot('lens_drag');

    await g.up();
    for (var i = 0; i < 45; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await shot('lens_settled');
  });
}
