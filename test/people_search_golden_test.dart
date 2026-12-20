import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/screens/people.dart';
import '_harness.dart';

void main() {
  testWidgets('people search header at 390x844', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final c = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: harnessTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          toolbarHeight: 74,
          leadingWidth: 40,
          leading: const Icon(Icons.arrow_forward_rounded),
          title: PeopleSearchField(controller: c, hint: 'ابحث باسم المستخدم', onChanged: (_) {}),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 0, left: 4),
              child: IconButton(icon: const Icon(Icons.close_rounded), visualDensity: VisualDensity.compact, onPressed: () {}),
            ),
          ],
        ),
        body: const SizedBox.expand(),
      )),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/people_search_390.png'));
  });
}
