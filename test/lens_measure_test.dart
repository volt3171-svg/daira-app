import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

const items = [
  GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
  GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'شات'),
  GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'الكتاب'),
  GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: 'الكورة'),
  GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'البروفايل'),
];

void main() {
  testWidgets('قياسات العدسة على ٣٩٢', (tester) async {
    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(392, 850), devicePixelRatio: 1),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: GlassTabBar(items: items, index: 2, onSelect: (_) {}),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final cap0 = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final lens0 = tester.getRect(find.byKey(const ValueKey('barLens')));
    debugPrint('REST capsule=$cap0 (h=${cap0.height}) lens=$lens0 (w=${lens0.width} h=${lens0.height}) '
        'topGap=${(lens0.top - cap0.top).toStringAsFixed(2)} bottomGap=${(cap0.bottom - lens0.bottom).toStringAsFixed(2)} '
        'slot=${(cap0.width / 5).toStringAsFixed(2)} wOverSlot=${(lens0.width / (cap0.width / 5)).toStringAsFixed(3)} '
        'hOverCapsule=${(lens0.height / cap0.height).toStringAsFixed(3)}');

    // ضغط وسحب
    final g = await tester.startGesture(cap0.center);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final capP = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final lensP = tester.getRect(find.byKey(const ValueKey('barLens')));
    debugPrint('PRESS capsule=$capP (h=${capP.height}) lens=$lensP (w=${lensP.width} h=${lensP.height}) '
        'spillTop=${(capP.top - lensP.top).toStringAsFixed(2)} spillBottom=${(lensP.bottom - capP.bottom).toStringAsFixed(2)} '
        'wOverSlot=${(lensP.width / (cap0.width / 5)).toStringAsFixed(3)} hOverCapsule=${(lensP.height / capP.height).toStringAsFixed(3)}');

    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(18, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final capD = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final lensD = tester.getRect(find.byKey(const ValueKey('barLens')));
    debugPrint('DRAG capsule=$capD lens=$lensD (w=${lensD.width} h=${lensD.height}) '
        'spillTop=${(capD.top - lensD.top).toStringAsFixed(2)} spillBottom=${(lensD.bottom - capD.bottom).toStringAsFixed(2)} '
        'wOverSlot=${(lensD.width / (cap0.width / 5)).toStringAsFixed(3)} hOverCapsule=${(lensD.height / capD.height).toStringAsFixed(3)}');
    await g.up();
    await tester.pumpAndSettle();
  });
}
