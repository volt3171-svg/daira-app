import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/strings.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

void main() {
  testWidgets('inline banner in a chat screen', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    Widget bubble(String t, {required bool mine}) => Align(
          alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            decoration: BoxDecoration(
              color: mine ? kPrimary : const Color(0xFF16211D),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(t, style: TextStyle(fontSize: 14, height: 1.6, color: mine ? Colors.white : null)),
          ),
        );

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
          home: Builder(builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('كريم')),
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 12), children: [
                    bubble('ازيك يا كريم، ممكن أسألك في الدرس؟', mine: true),
                    bubble('أهلاً. محتاج تقبل الطلب الأول وانا أرد عليك.', mine: false),
                  ]),
                ),
                InlineBanner(
                  message: T('friends_only'),
                  actionLabel: T('send_request'),
                  onAction: () {},
                  onClose: () {},
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, shape: BoxShape.circle),
                      child: const Icon(Icons.attach_file_rounded, size: 21),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Container(
                      height: 44,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, borderRadius: BorderRadius.circular(22)),
                      child: const Text('اكتب رسالتك...', style: TextStyle(fontSize: 14)),
                    )),
                  ]),
                ),
              ]),
            ),
          )),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/banner_real.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
