import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

const tabs = [
  GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
  GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'شات'),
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0B0E13),
        body: Align(
          alignment: Alignment.bottomCenter,
          child: GlassTabBar(items: tabs, index: i, onSelect: (v) => setState(() => i = v)),
        ),
      );
}

void main() {
  testWidgets('motion profile', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392 * 2, 400 * 2);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: AppState(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: const Host(),
      ),
    ));
    await t.pumpAndSettle();

    double scaleOf() {
      final tr = t.widget<Transform>(find.descendant(of: find.byType(GlassTabBar), matching: find.byType(Transform)).first);
      return tr.transform.getMaxScaleOnAxis();
    }

    final book = t.getCenter(find.text('الكتاب'));
    final ball = t.getCenter(find.text('الكورة'));

    final g = await t.startGesture(book);
    for (var ms = 16; ms <= 480; ms += 16) {
      await t.pump(const Duration(milliseconds: 16));
      if (ms % 80 == 0) print('press t=${ms}ms scale=${scaleOf().toStringAsFixed(4)}');
    }
    for (var ms = 16; ms <= 240; ms += 16) {
      await g.moveTo(Offset(book.dx + (ball.dx - book.dx) * ms / 240, book.dy));
      await t.pump(const Duration(milliseconds: 16));
      if (ms % 80 == 0) print('drag  t=${ms}ms scale=${scaleOf().toStringAsFixed(4)}');
    }
    await g.up();
    for (var ms = 16; ms <= 720; ms += 16) {
      await t.pump(const Duration(milliseconds: 16));
      if (ms % 120 == 0) print('after t=${ms}ms scale=${scaleOf().toStringAsFixed(4)}');
    }
    print('selected after release = ${(t.state<HostState>(find.byType(Host))).i}');
  });
}
