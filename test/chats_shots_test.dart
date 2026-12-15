import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/chats_list.dart';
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
  testWidgets('البحث مع الكيبورد مفتوح', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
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
            extendBody: true,
            body: const ChatsTab2(),
            bottomNavigationBar: GlassTabBar(items: tabs, index: 1, onSelect: (_) {}),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byType(TextField).first);
    t.view.viewInsets = const FakeViewPadding(bottom: 1000);
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(seconds: 1));

    debugPrint('KB VISIBLE: ${t.testTextInput.isVisible}');
    debugPrint('INSETS: ${MediaQuery.of(t.element(find.byType(ChatsTab2))).viewInsets}');
    final sc = t.widget<Scaffold>(find.byType(Scaffold).last);
    debugPrint('FAB NULL? ${sc.floatingActionButton == null}');
    debugPrint('GLASS COUNT: ${find.byType(GlassSquareButton).evaluate().length}');
    expect(t.widget<Scaffold>(find.byType(Scaffold).last).floatingActionButton, isNull, reason: 'الزر العايم لازم يختفي وقت البحث');
    final r = t.getRect(find.byType(TextField).first);
    debugPrint('SEARCH RECT: $r');
    expect(r.top, greaterThan(60.0), reason: 'خانة البحث تحت الهيدر بمسافة');

    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 3.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/chats_search_kb2.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    img.dispose();
  }, timeout: const Timeout(Duration(seconds: 25)));
}
