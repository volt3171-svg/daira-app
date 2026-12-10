import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/home.dart' show AssistantMark;

void main() {
  testWidgets('السحب بيمطط الزر وبيرجع مكانه بالسبرينج', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: JellyMotion(size: 62, interactive: true, onTap: () => tapped++, child: const AssistantMark()),
        ),
      ),
    ));
    final start = tester.getCenter(find.byType(AssistantMark));
    final g = await tester.startGesture(start);
    await g.moveBy(const Offset(12, -6));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveBy(const Offset(20, -10));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveBy(const Offset(13, -9));
    await tester.pump(const Duration(milliseconds: 16));
    final moved = tester.getCenter(find.byType(AssistantMark));
    expect((moved - start).distance, greaterThan(10), reason: 'الزر لازم يمشي مع الصباع');
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    final back = tester.getCenter(find.byType(AssistantMark));
    expect((back - start).distance, lessThan(3), reason: 'لازم يرجع مكانه');
    await tester.tap(find.byType(AssistantMark));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped, 1);
  });
}
