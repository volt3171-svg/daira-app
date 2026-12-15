import 'package:app/typing_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('فقاعة الكتابة بتطلع تلات نقط وبتتحرك', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TypingBubble())));
    await tester.pump(const Duration(milliseconds: 120));

    final dots = find.descendant(of: find.byType(TypingBubble), matching: find.byType(Opacity));
    expect(dots, findsNWidgets(3), reason: 'لازم تبقى تلات نقط بالظبط');

    final before = tester.widget<Opacity>(dots.first).opacity;
    await tester.pump(const Duration(milliseconds: 220));
    final after = tester.widget<Opacity>(dots.first).opacity;
    expect(after, isNot(before), reason: 'النقط لازم تنبض');

    // نقفل الأنيميشن قبل ما التست يخلص
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('اسم اللي بيكتب بيظهر في الجروبات', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TypingBubble(name: 'أحمد'))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أحمد'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('من غير اسم في الشات الفردي', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TypingBubble())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أحمد'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
