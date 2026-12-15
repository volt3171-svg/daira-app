import 'package:app/rules_consent.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {Brightness b = Brightness.dark}) => MaterialApp(
      theme: buildTheme(b, step: b == Brightness.dark ? 2 : 0),
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: child,
            ),
          ),
        ),
      ),
    );

/// بيضغط على جزء معيّن من سطر (لينك جوه نص).
Future<void> tapSpan(WidgetTester tester, Key key, int start, int end) async {
  final para = tester.renderObject<RenderParagraph>(find.byKey(key));
  final boxes = para.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: end));
  expect(boxes, isNotEmpty, reason: 'مش لاقي مكان اللينك في السطر');
  await tester.tapAt(para.localToGlobal(boxes.first.toRect().center));
  await tester.pump();
}

void main() {
  testWidgets('الكارت كله بيتضغط ويقلب الاختيار', (tester) async {
    final calls = <bool>[];
    await tester.pumpWidget(host(RulesConsentCard(value: false, onChanged: calls.add)));

    // تحت في الكارت، بعيد عن أي نص أو لينك
    final r = tester.getRect(find.byType(RulesConsentCard));
    await tester.tapAt(Offset(r.left + 8, r.bottom - 6));
    await tester.pump(const Duration(milliseconds: 250));

    expect(calls, [true], reason: 'الكارت كله لازم يكون منطقة ضغط');
  });

  testWidgets('لينك الخصوصية بيفتح صفحة الخصوصية ومابيقلبش الاختيار', (tester) async {
    final calls = <bool>[];
    final opened = <String>[];
    await tester.pumpWidget(host(RulesConsentCard(
      value: false,
      onChanged: calls.add,
      openUrl: (u) async => opened.add(u),
    )));

    final a = T('agree_privacy_a').length;
    final b = T('agree_privacy_b').length;
    await tapSpan(tester, const Key('rules_card_body'), a, a + b);

    expect(opened, [kPrivacyUrl]);
    expect(calls, isEmpty, reason: 'اللينك مايقلبش الاختيار');
  });

  testWidgets('لينك القواعد بيفتح صفحة القواعد ومابيقلبش الاختيار', (tester) async {
    final calls = <bool>[];
    final opened = <String>[];
    await tester.pumpWidget(host(RulesConsentCard(
      value: false,
      onChanged: calls.add,
      openUrl: (u) async => opened.add(u),
    )));

    final a = T('agree_rules_a').length;
    final b = T('agree_rules_b').length;
    await tapSpan(tester, const Key('rules_card_title'), a, a + b);

    expect(opened, [kRulesUrl]);
    expect(calls, isEmpty);
  });

  testWidgets('الكارت شغال في الفاتح والغامق من غير مشاكل', (tester) async {
    for (final b in [Brightness.dark, Brightness.light]) {
      for (final v in [false, true]) {
        await tester.pumpWidget(host(RulesConsentCard(value: v, onChanged: (_) {}), b: b));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      }
    }
  });
}
