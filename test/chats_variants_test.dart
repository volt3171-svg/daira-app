import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

class Row0 {
  final String name, preview, time;
  final int unread;
  final bool group, pinned, assistant, gone, sentByMe, read;
  const Row0(this.name, this.preview, this.time, {this.unread = 0, this.group = false, this.pinned = false, this.assistant = false, this.gone = false, this.sentByMe = false, this.read = false});
}

const data = [
  Row0('مساعد دايرة', 'جاهز أساعدك في مذاكرة النهارده', '', pinned: true, assistant: true),
  Row0('مريم أشرف', 'تمام، هبعتلك الملخص بعد المحاضرة', '9:41 م', unread: 3),
  Row0('أصحاب الكلية', 'نور: مين جاي بكرة المذاكرة؟', '8:15 م', group: true, unread: 12),
  Row0('كريم عادل', 'صورة', '7:02 م', sentByMe: true, read: true),
  Row0('هدى مصطفى', 'شكراً على الملاحظات', 'أمس', sentByMe: true),
  Row0('مستخدم سابق', 'مفيش رسايل لسه', '', gone: true),
];

Widget av(Row0 r, double size) {
  if (r.assistant) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF1F2330), border: Border.all(color: const Color(0xFFE3B872).withValues(alpha: 0.55), width: 2)),
        child: Icon(Icons.auto_awesome_rounded, color: const Color(0xFFE3B872), size: size * 0.46));
  }
  if (r.gone) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF232838)),
        child: Icon(Icons.person_off_outlined, color: const Color(0xFF7C859C), size: size * 0.44));
  }
  if (r.group) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF1C3A33)),
        child: Icon(Icons.groups_rounded, color: kSlateText, size: size * 0.5));
  }
  return Avatar(name: r.name, size: size);
}

Widget badge(int n) => Container(
    constraints: const BoxConstraints(minWidth: 22), height: 22, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(color: kSlate, borderRadius: BorderRadius.circular(11)),
    child: Text(arNum(n), style: const TextStyle(color: kInk, fontSize: 12, fontWeight: FontWeight.w800)));

const dim = Color(0xFF8B94AA);

Widget navBar() => Container(
    height: 64, color: const Color(0xFF111522),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      const Icon(Icons.home_rounded, color: dim), const Icon(Icons.sports_soccer_rounded, color: dim),
      const Icon(Icons.menu_book_rounded, color: dim),
      Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), decoration: BoxDecoration(color: kSlate.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.chat_bubble_rounded, color: Colors.black, size: 22)),
      const Icon(Icons.person_rounded, color: dim)]));

Widget frame(String label, Widget body) => SizedBox(width: 392, height: 850, child: Column(children: [
      Container(height: 26, alignment: Alignment.center, color: const Color(0xFF3A3F52), child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white))),
      Expanded(child: ColoredBox(color: const Color(0xFF080A10), child: body)),
      navBar(),
    ]));

// A: نفس الترتيب الحالي (الصورة شمال)، بحث + تابات مقسومة + المساعد مثبّت في كارت
Widget varA() {
  Widget row(Row0 r) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: r.gone ? dim : Colors.white))),
            Text(r.time, style: TextStyle(fontSize: 11.5, color: r.unread > 0 ? kSlateText : dim, fontWeight: FontWeight.w600))]),
          const SizedBox(height: 4),
          Row(children: [
            if (r.sentByMe) Padding(padding: const EdgeInsetsDirectional.only(end: 4), child: Icon(r.read ? Icons.done_all_rounded : Icons.done_rounded, size: 15, color: r.read ? kSlateText : dim)),
            Expanded(child: Text(r.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: r.unread > 0 ? Colors.white70 : dim, fontWeight: r.unread > 0 ? FontWeight.w600 : FontWeight.w400))),
            if (r.unread > 0) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: badge(r.unread))]),
        ])),
        const SizedBox(width: 12),
        av(r, 54),
      ]));
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 14),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
      const Icon(Icons.notifications_none_rounded, color: Colors.white), const SizedBox(width: 14), const Icon(Icons.groups_rounded, color: Colors.white),
      const Spacer(), const Text('المحادثات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white))])),
    const SizedBox(height: 14),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(height: 42, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: const Color(0xFF141826), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [const Icon(Icons.search_rounded, color: dim, size: 20), const SizedBox(width: 8), const Text('دوّر في المحادثات', style: TextStyle(color: dim, fontSize: 14))]))),
    const SizedBox(height: 12),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(height: 38, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: const Color(0xFF141826), borderRadius: BorderRadius.circular(19)),
        child: Row(children: [
          Expanded(child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: kSlate.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)), child: const Text('محادثات', style: TextStyle(color: kSlateText, fontWeight: FontWeight.w800, fontSize: 13.5)))),
          const Expanded(child: Center(child: Text('مجموعات', style: TextStyle(color: dim, fontWeight: FontWeight.w700, fontSize: 13.5))))]))),
    const SizedBox(height: 8),
    for (var i = 0; i < data.length; i++) ...[
      if (data[i].pinned)
        Container(margin: const EdgeInsets.fromLTRB(12, 4, 12, 4), decoration: BoxDecoration(color: const Color(0xFF141826), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE3B872).withValues(alpha: 0.22))), child: row(data[i]))
      else ...[row(data[i]), Padding(padding: const EdgeInsets.only(right: 82, left: 16), child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.07)))],
    ],
  ]);
}

// B: كروت منفصلة، تابات بخط سفلي مع عدّاد، غير المقروء بحدّ أخضر خفيف
Widget varB() {
  Widget card(Row0 r) => Container(
      margin: const EdgeInsets.fromLTRB(14, 5, 14, 5), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF131724), borderRadius: BorderRadius.circular(20), border: Border.all(color: r.unread > 0 ? kSlate.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.05))),
      child: Row(children: [
        av(r, 48), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: r.gone ? dim : Colors.white)),
          const SizedBox(height: 3),
          Text(r.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: r.unread > 0 ? Colors.white70 : dim)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(r.time, style: TextStyle(fontSize: 11, color: r.unread > 0 ? kSlateText : dim)),
          const SizedBox(height: 6),
          if (r.unread > 0) badge(r.unread) else if (r.pinned) const Icon(Icons.push_pin_rounded, size: 15, color: dim) else const SizedBox(height: 22),
        ]),
      ]));
  Widget tab(String t, int n, bool on) => Expanded(child: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(t, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: on ? Colors.white : dim)),
          if (n > 0) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: on ? kSlate : const Color(0xFF232838), borderRadius: BorderRadius.circular(9)), child: Text(arNum(n), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: on ? kInk : dim)))]])),
        Container(height: 2.5, color: on ? kSlate : Colors.transparent)]));
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 14),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
      const Icon(Icons.search_rounded, color: Colors.white), const SizedBox(width: 14), const Icon(Icons.notifications_none_rounded, color: Colors.white),
      const Spacer(), const Text('المحادثات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white))])),
    const SizedBox(height: 6),
    Row(children: [tab('محادثات', 3, true), tab('مجموعات', 1, false)]),
    Divider(height: 1, color: Colors.white.withValues(alpha: 0.07)),
    const SizedBox(height: 6),
    for (final r in data) card(r),
  ]);
}

// C: مدمجة، الصورة يمين (ترتيب العربي المعتاد)، عناوين أقسام، علامات القراءة
Widget varC() {
  Widget row(Row0 r) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(children: [
        av(r, 50), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: r.unread > 0 ? FontWeight.w800 : FontWeight.w700, color: r.gone ? dim : Colors.white)),
          const SizedBox(height: 3),
          Row(children: [
            if (r.sentByMe) Padding(padding: const EdgeInsetsDirectional.only(end: 4), child: Icon(r.read ? Icons.done_all_rounded : Icons.done_rounded, size: 14, color: r.read ? kSlateText : dim)),
            Expanded(child: Text(r.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: dim)))]),
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(r.time, style: TextStyle(fontSize: 11, color: r.unread > 0 ? kSlateText : dim)),
          const SizedBox(height: 6),
          if (r.unread > 0) Container(width: 10, height: 10, decoration: const BoxDecoration(color: kSlate, shape: BoxShape.circle)) else const SizedBox(height: 10),
        ]),
      ]));
  Widget sec(String t) => Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 2), child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: dim)));
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 14),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
      const Text('المحادثات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
      const Spacer(), const Icon(Icons.groups_rounded, color: Colors.white), const SizedBox(width: 14), const Icon(Icons.notifications_none_rounded, color: Colors.white), const SizedBox(width: 14), const Icon(Icons.search_rounded, color: Colors.white)])),
    const SizedBox(height: 12),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
      for (final t in [['محادثات', true], ['مجموعات', false]]) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(color: (t[1] as bool) ? kSlate.withValues(alpha: 0.16) : Colors.transparent, borderRadius: BorderRadius.circular(20), border: Border.all(color: (t[1] as bool) ? kSlate.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.1))),
          child: Text(t[0] as String, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: (t[1] as bool) ? kSlateText : dim))))])),
    sec('مثبّتة'),
    row(data[0]),
    sec('الأحدث'),
    for (final r in data.skip(1)) row(r),
  ]);
}

void main() {
  testWidgets('chats list variants', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size((392 * 3 + 40) * 2.0, 850 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false, theme: harnessTheme(), locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: Scaffold(backgroundColor: const Color(0xFF202431), body: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
            frame('أ. هادي: بحث + تابات + المساعد مثبّت', varA()), const SizedBox(width: 20),
            frame('ب. كروت منفصلة', varB()), const SizedBox(width: 20),
            frame('ج. مدمجة، الصورة يمين', varC()),
          ]))),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final im = await b.toImage(pixelRatio: 1.0);
      final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chats_variants.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
