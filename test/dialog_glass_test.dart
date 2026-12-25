import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';

Widget _app(Widget dialog) => MaterialApp(
      theme: buildTheme(Brightness.dark),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    showGlassDialog<void>(context: c, builder: (_) => dialog),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('dialog card is content sized, not full screen', (t) async {
    t.view.physicalSize = const Size(720, 1600);
    t.view.devicePixelRatio = 2.0;
    await t.pumpWidget(_app(const DairaDialog(
      title: 'تسجيل الخروج؟',
      cancelLabel: 'إلغاء',
      confirmLabel: 'تسجيل الخروج',
    )));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    final size = t.getSize(find.byType(DairaDialog));
    expect(size.width, lessThan(360));
    expect(size.height, lessThan(400));
    // الكارت لازم يتوسّط الشاشة مش ياخدها كلها.
    final box = t.getRect(find.byType(DairaDialog));
    expect(box.top, greaterThan(100));
  });

  testWidgets('dialog text has no underline from the route', (t) async {
    t.view.physicalSize = const Size(720, 1600);
    t.view.devicePixelRatio = 2.0;
    await t.pumpWidget(_app(const DairaDialog(
      title: 'حذف الحساب نهائي؟',
      body: 'كل حاجة هتتمسح ومش هترجع تاني.',
      cancelLabel: 'إلغاء',
      confirmLabel: 'حذف الحساب',
      danger: true,
    )));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    for (final txt in t.widgetList<Text>(find.byType(Text))) {
      final d = txt.style?.decoration;
      expect(d == null || d == TextDecoration.none, isTrue,
          reason: 'نص من غير decoration تحت: ${txt.data}');
    }
    final style = DefaultTextStyle.of(t.element(find.byType(DairaDialog))).style;
    expect(style.decoration == null || style.decoration == TextDecoration.none,
        isTrue);
  });
}
