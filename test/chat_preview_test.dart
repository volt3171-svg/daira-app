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

Widget _dateChip(String t) => Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(fontSize: 11, color: _muted)),
      ),
    );

Widget _userBubble(String text, {String? file}) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 280),
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: 0.18),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18), topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18), bottomRight: Radius.circular(6)),
            border: Border.all(color: kPrimary.withValues(alpha: 0.32)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: const TextStyle(fontSize: 13, height: 1.6, color: _ink)),
            if (file != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.picture_as_pdf_rounded, size: 15, color: kSlateText),
                  const SizedBox(width: 6),
                  Text(file, style: const TextStyle(fontSize: 11, color: _ink)),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.done_all_rounded, size: 13, color: kSlateText),
          const SizedBox(width: 4),
          Text('10:42 م', style: const TextStyle(fontSize: 10.5, color: _muted)),
        ]),
      ],
    );

Widget _aiBubble(String text) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 290),
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          decoration: const BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18), topRight: Radius.circular(18),
                bottomLeft: Radius.circular(6), bottomRight: Radius.circular(18)),
          ),
          child: Text(text, style: const TextStyle(fontSize: 13, height: 1.7, color: _ink)),
        ),
        const SizedBox(height: 4),
        const Text('10:43 م', style: TextStyle(fontSize: 10.5, color: _muted)),
      ],
    );

Widget _suggestions() => Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlateText.withValues(alpha: 0.18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('جرّب نفسك: ما مشتقة 4س³؟',
            style: TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w700, color: _ink)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in ['12 س²', '4 س²', 'مش متأكد، اشرح تاني'])
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kSlateText.withValues(alpha: 0.45)),
              ),
              child: Text(o, style: const TextStyle(fontSize: 12, color: _mint)),
            ),
        ]),
      ]),
    );

const _mint = Color(0xFF7BE3BF);

Widget _header() => Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1B2621))),
      ),
      child: Row(children: [
        const Icon(Icons.arrow_forward_rounded, size: 23, color: _ink),
        const SizedBox(width: 12),
        SizedBox(
          width: 46, height: 46,
          child: Stack(children: [
            Positioned(
              right: 0, top: 2,
              child: Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      begin: Alignment.topRight, end: Alignment.bottomLeft,
                      colors: [kPrimary, kSlateText.withValues(alpha: 0.85)]),
                  boxShadow: [BoxShadow(color: kPrimary.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 3))],
                ),
                child: const Icon(Icons.auto_awesome_rounded, size: 20, color: Color(0xFF0B1512)),
              ),
            ),
            Positioned(
              right: 0, bottom: 0,
              child: Container(
                width: 17, height: 17,
                padding: const EdgeInsets.all(1.5),
                decoration: const BoxDecoration(color: Color(0xFF0E1512), shape: BoxShape.circle),
                child: Container(
                  decoration: const BoxDecoration(color: kSlateText, shape: BoxShape.circle),
                  child: const Icon(Icons.chat_bubble_rounded, size: 8, color: Color(0xFF0B1512)),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('مساعد دايرة', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _ink)),
            SizedBox(height: 3),
            Text('أسلوب معلم · باقي 7 رسائل', style: TextStyle(fontSize: 11.5, color: _muted)),
          ]),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.tune_rounded, size: 21, color: Color(0xFFA9BDB5)),
        const SizedBox(width: 20),
        const Icon(Icons.history_rounded, size: 22, color: Color(0xFFA9BDB5)),
        const SizedBox(width: 20),
        const Icon(Icons.add_rounded, size: 24, color: Color(0xFFA9BDB5)),
      ]),
    );

Widget _inputBar() => Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: _card, shape: BoxShape.circle),
          child: const Icon(Icons.add_rounded, size: 22, color: _muted),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
            child: const Text('اكتب سؤالك...', style: TextStyle(fontSize: 12.5, color: _muted)),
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

void main() {
  testWidgets('chat preview', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(RepaintBoundary(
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
                _header(),
                Expanded(
                  child: ListView(padding: const EdgeInsets.symmetric(horizontal: 14), children: [
                    _dateChip('النهاردة'),
                    Align(alignment: Alignment.centerLeft, child: _aiBubble('أهلاً يا عبدالرحمن. تحب نبدأ بإيه النهاردة؟')),
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: _userBubble('ممكن تشرح لي التفاضل ببساطة؟', file: 'درس-التفاضل.pdf')),
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerLeft, child: _aiBubble(
                        'التفاضل بيديك ميل المنحنى عند أي نقطة. مشتقة 3س² هي 6س: نضرب الأس في المعامل وننقص الأس واحد.')),
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerLeft, child: _suggestions()),
                    const SizedBox(height: 20),
                  ]),
                ),
                _inputBar(),
              ]),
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
      File('/downloads/chat_preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
