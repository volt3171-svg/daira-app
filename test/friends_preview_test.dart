import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

const _ink = Color(0xFFE9F1EE);
const _muted = Color(0xFF8AA39A);
const _card = Color(0xFF16211D);

Widget _bubble(String text, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(
          color: mine ? kPrimary.withValues(alpha: 0.18) : _card,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(text, style: const TextStyle(fontSize: 13, height: 1.6, color: _ink)),
      ),
    );

Widget _inputBar() => Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: const BoxDecoration(color: _card, shape: BoxShape.circle),
          child: const Icon(Icons.add_rounded, size: 22, color: _muted),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
            child: const Text('اكتب رسالتك...', style: TextStyle(fontSize: 12.5, color: _muted)),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 42, height: 42,
          decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle),
          child: const Icon(Icons.send_rounded, size: 19, color: Color(0xFF0B1512)),
        ),
      ]),
    );

// (b) inline banner above the input bar, stays until tapped or dismissed
Widget _inlineBanner() => Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kDanger.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        Container(
          width: 26, height: 26,
          decoration: BoxDecoration(color: kDanger.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: const Icon(Icons.lock_outline_rounded, size: 15, color: kDanger),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('لازم يقبل طلبك الأول عشان تبعته رسالة',
              style: TextStyle(fontSize: 12, height: 1.5, color: _ink)),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () {},
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: kPrimary,
            foregroundColor: const Color(0xFF0B1512),
          ),
          child: const Text('ابعت الطلب', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.close_rounded, size: 17, color: _muted),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        ),
      ]),
    );

Widget _label(String n, String caption) => Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(children: [
        Container(
          width: 24, height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle),
          child: Text(n, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0B1512))),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(caption, style: const TextStyle(fontSize: 11.5, color: _muted))),
      ]),
    );

void main() {
  testWidgets('friends-only message: two options', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    Widget screen({required bool inline}) => RepaintBoundary(
          key: const ValueKey('shot'),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: harnessTheme(),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
              home: Scaffold(
                body: SafeArea(
                  child: Column(children: [
                    _label(inline ? '٢' : '١',
                        inline ? 'بانر جوه الشاشة فوق خانة الكتابة، بيفضل لحد ما يدوس أو يقفله' : 'زي ما هو دلوقتي: رسالة بتظهر 6 ثواني وفيه زر'),
                    Expanded(
                      child: ListView(padding: const EdgeInsets.symmetric(horizontal: 14), children: [
                        _bubble('ازيك يا كريم، ممكن أسألك في الدرس؟', mine: true),
                        _bubble('أهلاً. ابعت طلب صداقة الأول وانا أرد عليك.', mine: false),
                        _bubble('طيب بعته', mine: true),
                      ]),
                    ),
                    if (inline) _inlineBanner(),
                    _inputBar(),
                  ]),
                ),
              ),
            ),
          ),
        );

    // option 1: the current behaviour, the real SnackBar the app shows today
    await tester.pumpWidget(screen(inline: false));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(Scaffold));
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: const Text('لازم يقبل طلبك الأول عشان تبعته رسالة'),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(label: 'ابعت الطلب', onPressed: () {}),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    var b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/friends_option1.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });

    // option 2
    ScaffoldMessenger.of(ctx).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen(inline: true));
    await tester.pumpAndSettle();
    b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/friends_option2.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
