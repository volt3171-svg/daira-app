import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/study_tab.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  final rank = <String, dynamic>{
    'city': 'المحلة الكبرى - حي الجمهورية',
    'rows': [
      {'name': 'محمود عبد الرحمن', 'minutes': 1230, 'photo': null, 'mine': false},
      {'name': 'يوسف السيد', 'minutes': 65, 'photo': null, 'mine': true},
      {'name': 'أنس محمد', 'minutes': 45, 'photo': null, 'mine': false},
      {'name': 'كريم فتحي', 'minutes': 40, 'photo': null, 'mine': false},
      {'name': 'عمر خالد', 'minutes': 30, 'photo': null, 'mine': false},
      {'name': 'زياد مصطفى', 'minutes': 25, 'photo': null, 'mine': false},
      {'name': 'حسن عادل', 'minutes': 20, 'photo': null, 'mine': false},
      {'name': 'مصطفى كامل', 'minutes': 15, 'photo': null, 'mine': false},
      {'name': 'طه إبراهيم', 'minutes': 10, 'photo': null, 'mine': false},
      {'name': 'سيف الدين', 'minutes': 5, 'photo': null, 'mine': false},
    ],
  };

  Future<void> render(WidgetTester tester, double width, String file) async {
    tester.view.physicalSize = Size(width * 3, 1400);
    tester.view.devicePixelRatio = 3.0;
    await tester.pumpWidget(RepaintBoundary(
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
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Builder(builder: (context) => Column(children: [
                RankCard(rank: rank),
                const SizedBox(height: 12),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < rank['rows']!.length; i++)
                        rankRow(context, context.read<AppState>(), i + 1, rank['rows']![i]),
                    ]),
                  ),
                ),
              ])),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('rank card, wide', (tester) async {
    await loadPreviewFonts();
    addTearDown(tester.view.reset);
    await render(tester, 390, '/downloads/rank_card.png');
  });

  testWidgets('rank card, narrow', (tester) async {
    await loadPreviewFonts();
    addTearDown(tester.view.reset);
    await render(tester, 320, '/downloads/rank_card_narrow.png');
  });
}
