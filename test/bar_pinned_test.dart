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

void main() {
  testWidgets('bar stays pinned at the bottom while the page scrolls', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(392 * 3, 850 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(ChangeNotifierProvider<AppState>.value(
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
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, GlassTabBar.contentPad),
            children: [
              for (var i = 0; i < 30; i++)
                Container(height: 80, margin: const EdgeInsets.only(bottom: 8), color: const Color(0xFF1B2029),
                    alignment: Alignment.center, child: Text('صف $i')),
            ],
          ),
          bottomNavigationBar: GlassTabBar(items: tabs, index: 0, onSelect: (_) {}),
        ),
      ),
    ));
    await t.pumpAndSettle();

    final screenH = t.view.physicalSize.height / t.view.devicePixelRatio;
    final before = t.getRect(find.byType(GlassTabBar));
    final capBefore = t.getRect(find.descendant(of: find.byType(GlassTabBar), matching: find.byType(Transform)).first);
    print('screen=${screenH.toStringAsFixed(1)} bar=$before capsule=$capBefore');

    await t.drag(find.byType(ListView), const Offset(0, -700));
    await t.pumpAndSettle();
    final after = t.getRect(find.byType(GlassTabBar));
    final capAfter = t.getRect(find.descendant(of: find.byType(GlassTabBar), matching: find.byType(Transform)).first);
    print('after scroll bar=$after capsule=$capAfter');

    expect(after.top, closeTo(before.top, 0.01));
    expect(after.bottom, closeTo(screenH, 0.01));
    expect(capAfter.bottom, closeTo(screenH - GlassTabBar.barInset, 0.01));
    expect(capAfter.height, closeTo(GlassTabBar.barHeight, 0.01));
  });
}
