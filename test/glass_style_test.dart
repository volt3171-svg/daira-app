import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// الزجاج المختار: خفيف (تعبئة ٥٪، ضباب ٨)، والحوارات والشيتس بيبقوا زجاج،
/// وفي الوضع العادي مفيش أي ضباب ولا إطار.
void main() {
  test('الشكل المختار: زجاج أبيض بحبر غامق', () {
    expect(GlassStyle.fill, greaterThan(0.8));
    expect(GlassStyle.blurSigma, 8);
    expect(GlassStyle.onGlass.computeLuminance(), lessThan(0.2));
  });

  testWidgets('الحوار زجاج في وضع الزجاج، وعادي في الوضع العادي', (t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(
      navigatorKey: nav,
      theme: buildTheme(Brightness.dark),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => showGlassDialog<void>(
            context: c,
            builder: (_) => const AlertDialog(title: Text('تأكيد')),
          ),
          child: const Text('افتح'),
        ),
      ),
    ));

    gGlass.value = true;
    await t.tap(find.text('افتح'));
    await t.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsWidgets, reason: 'الحوار لازم يبقى عليه ضباب في وضع الزجاج');
    nav.currentState!.pop();
    await t.pumpAndSettle();

    gGlass.value = false;
    await t.tap(find.text('افتح'));
    await t.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing, reason: 'الوضع العادي من غير أي ضباب');
    gGlass.value = true;
  });
}
