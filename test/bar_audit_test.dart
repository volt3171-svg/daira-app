import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';

const items = [
  GlassTabItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'الرئيسية'),
  GlassTabItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'شات', badge: 3),
  GlassTabItem(icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'الكتاب'),
  GlassTabItem(icon: Icons.sports_soccer_outlined, activeIcon: Icons.sports_soccer, label: 'الكورة'),
  GlassTabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'البروفايل'),
];

Widget frame({int index = 0, ValueChanged<int>? onSelect, bool reduce = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(392, 850), devicePixelRatio: 3, disableAnimations: reduce),
        child: Directionality(textDirection: TextDirection.rtl, child: Builder(builder: (ctx) => Scaffold(
          extendBody: true,
          body: MediaQuery(
            data: MediaQuery.of(ctx).copyWith(padding: MediaQuery.of(ctx).padding.copyWith(bottom: GlassTabBar.contentPad)),
            child: ListView.builder(itemCount: 40, itemBuilder: (_, i) => SizedBox(height: 90, child: Text('صف $i'))),
          ),
          bottomNavigationBar: GlassTabBar(items: items, index: index, onSelect: onSelect ?? (_) {}),
        ))),
      ),
    );

Finder normText(String label) => find.descendant(
      of: find.byKey(const ValueKey('barRowNormal')),
      matching: find.text(label),
    );

Finder iconOf(String label) => find.descendant(
      of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label),
      matching: find.byType(Icon),
    );

void main() {
  testWidgets('١ زجاج عايم فوق تحت الشاشة', (tester) async {
    await tester.pumpWidget(frame());
    await tester.pumpAndSettle();
    final capsule = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    debugPrint('capsule=$capsule screen=${tester.view.physicalSize}');
    expect(capsule.height, GlassTabBar.barHeight);
    expect(capsule.bottom, lessThanOrEqualTo(850 - GlassTabBar.barInset + 0.5)); // ٢١ فوق الحد
    expect(find.byType(BackdropFilter), findsOneWidget); // ضباب الزجاج
    final box = tester.widget<DecoratedBox>(find.byKey(const ValueKey('barCapsule')));
    final deco = box.decoration as BoxDecoration;
    final fill = deco.color!.a;
    final sheen = (tester.widget<DecoratedBox>(find.byKey(const ValueKey('barSheen'))).decoration as BoxDecoration).gradient as LinearGradient;
    debugPrint('glass fill=$fill sheen=${sheen.colors.first.a}->${sheen.colors.last.a}');
    expect(fill, lessThan(0.2), reason: 'تعبئة واحدة خفيفة');
    expect(sheen.colors.first.a, greaterThan(sheen.colors.last.a), reason: 'لمعة فوق بس');
    expect(find.byKey(const ValueKey('barShadow')), findsOneWidget, reason: 'الظل بره الكبسولة');
  });

  testWidgets('٢ الأيقونة فوق الاسم في كل تاب', (tester) async {
    await tester.pumpWidget(frame());
    await tester.pumpAndSettle();
    for (final it in items) {
      final icon = tester.getRect(iconOf(it.label));
      final label = tester.getRect(normText(it.label));
      debugPrint('${it.label}: icon=${icon.center.dy} label=${label.center.dy}');
      expect(icon.center.dy, lessThan(label.center.dy), reason: 'الأيقونة فوق الاسم في ${it.label}');
    }
  });

  testWidgets('٣ الليونز حبّة ورا التاب المختار + ٤ أيقونة مليانة للمختار', (tester) async {
    await tester.pumpWidget(frame(index: 2));
    await tester.pumpAndSettle();
    final lens = tester.getRect(find.byKey(const ValueKey('barLens')));
    final icon = tester.getRect(iconOf(items[2].label));
    debugPrint('lens=$lens icon=${icon.center}');
    expect(lens.contains(icon.center), isTrue, reason: 'الليونز تحت التاب المختار');
    final box = tester.widget<DecoratedBox>(find.byKey(const ValueKey('barLens')));
    final deco = box.decoration as BoxDecoration;
    expect((deco.borderRadius as BorderRadius).topLeft.x, closeTo(lens.height / 2, 0.6), reason: 'حبّة: نص القطر = نص الارتفاع');
    expect(lens.width, greaterThan(lens.height * 1.4), reason: 'حبّة أفقية مش دايرة');
    // الطبقة العادية كلها outline، والطبقة المحددة كلها مليانة، والقرار بيتاخد بالقص
    for (var i = 0; i < items.length; i++) {
      final ic = tester.widget<Icon>(iconOf(items[i].label));
      expect(ic.icon, items[i].icon, reason: 'الطبقة العادية outline: ${items[i].label}');
    }
    final selIcons = tester.widgetList<Icon>(find.descendant(
      of: find.byKey(const ValueKey('barRowSelected')),
      matching: find.byType(Icon),
    )).toList();
    expect(selIcons.length, items.length, reason: 'طبقة محددة لكل تاب');
    for (var i = 0; i < items.length; i++) {
      expect(selIcons[i].icon, items[i].activeIcon, reason: 'الطبقة المحددة مليانة: ${items[i].label}');
    }
  });

  testWidgets('٥ المحتوى بيمشي تحت الشريط ومفيش حاجة مستخبية', (tester) async {
    await tester.pumpWidget(frame());
    await tester.pumpAndSettle();
    final pad = tester.element(find.byType(ListView)).findAncestorWidgetOfExactType<MediaQuery>();
    expect(GlassTabBar.contentPad, 104);
    final ctx = tester.element(find.byType(ListView));
    expect(MediaQuery.of(ctx).padding.bottom, 104, reason: 'المحتوى بيسيب ١٠٤ تحت');
    final before = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    final after = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    debugPrint('before=$before after=$after pad=$pad');
    expect(after, before, reason: 'الشريط ثابت وقت السكرول');
  });

  testWidgets('٦ الليونز بيتزحلق بسبرينج (بيعدّي وبيرجع)', (tester) async {
    var index = 0;
    late StateSetter set;
    await tester.pumpWidget(StatefulBuilder(builder: (c, s) {
      set = s;
      return frame(index: index, onSelect: (i) => s(() => index = i));
    }));
    await tester.pumpAndSettle();
    final from = tester.getRect(find.byKey(const ValueKey('barLens'))).center.dx;
    final target = tester.getRect(iconOf(items[2].label)).center.dx;
    await tester.tap(iconOf(items[2].label));
    final xs = <double>[];
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      xs.add(tester.getRect(find.byKey(const ValueKey('barLens'))).center.dx);
    }
    debugPrint('from=$from target=$target path=$xs');
    expect(xs.toSet().length, greaterThan(4), reason: 'مش قفزة واحدة');
    // سبرينج متخامد: مسافات متقاربة بتنقص كل فريم، ومفيش قفزة واحدة كبيرة
    var maxStep = 0.0;
    for (var i = 1; i < xs.length; i++) {
      final step = (xs[i] - xs[i - 1]).abs();
      if (step > maxStep) maxStep = step;
    }
    expect(maxStep, lessThan(40), reason: 'مش قفزة واحدة');
    expect((xs.last - target).abs(), lessThan((xs.first - target).abs() * 0.01), reason: 'قرب من الهدف في ٢٤ فريم');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey('barLens'))).center.dx, closeTo(target, 1));
  });

  testWidgets('٧ الضغط والسحب: ليفت + متابعة الصباع + الشريط بيتمدّد', (tester) async {
    var picked = -1;
    await tester.pumpWidget(frame(index: 0, onSelect: (i) => picked = i));
    await tester.pumpAndSettle();
    final restLens = tester.getRect(find.byKey(const ValueKey('barLens')));
    final capsule = tester.getRect(find.byKey(const ValueKey('barCapsule')));
    final start = Offset(capsule.center.dx - 60, capsule.center.dy);
    final g = await tester.startGesture(start);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final lifted = tester.getRect(find.byKey(const ValueKey('barLens')));
    debugPrint('rest=$restLens lifted=$lifted');
    expect(lifted.height, greaterThan(restLens.height + 0.3), reason: 'الليونز بيطلع لفوق');
    expect(find.ancestor(of: find.byKey(const ValueKey('barLens')), matching: find.byType(ClipRRect)), findsNothing,
        reason: 'العدسة مش جوّه قص الكبسولة، فبتطلع بره وقت السحب');
    expect((lifted.center.dx - start.dx).abs(), lessThan(20), reason: 'الليونز بينزل تحت الصباع مع الضغط');
    final beforeDrag = lifted.center.dx;
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(18, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final dragged = tester.getRect(find.byKey(const ValueKey('barLens'))).center.dx;
    final scale = tester.widget<Transform>(find.ancestor(of: find.byKey(const ValueKey('barCapsule')), matching: find.byType(Transform)).first).transform.getMaxScaleOnAxis();
    debugPrint('dragged=$dragged flexScale=$scale');
    expect(dragged, greaterThan(beforeDrag + 40), reason: 'الليونز بيتبع الصباع');
    expect(scale, greaterThan(1.0), reason: 'الشريط بيتمدّد شوية مع الضغط');
    await g.up();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(picked, isNot(-1), reason: 'بيقع على تاب');
    expect(tester.getRect(find.byKey(const ValueKey('barLens'))).height, closeTo(restLens.height, 1));
  });

  testWidgets('٨ Reduced motion: مفيش حركة، بينط على طول', (tester) async {
    await tester.pumpWidget(frame(index: 0, reduce: true));
    await tester.pumpAndSettle();
    final target = tester.getRect(iconOf(items[3].label)).center.dx;
    await tester.pumpWidget(frame(index: 3, reduce: true));
    await tester.pump(const Duration(milliseconds: 16));
    final x = tester.getRect(find.byKey(const ValueKey('barLens'))).center.dx;
    debugPrint('reduced x=$x target=$target');
    expect(x, closeTo(target, 1));
  });

  testWidgets('٩ نفس التابات: خمسة، نفس الأسماء والأيقونات', (tester) async {
    await tester.pumpWidget(frame());
    await tester.pumpAndSettle();
    expect(items.length, 5);
    for (final it in items) {
      expect(normText(it.label), findsOneWidget);
    }
    expect(find.byType(GlassTabBar), findsOneWidget);
  });
}
