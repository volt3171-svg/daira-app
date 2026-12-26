// تحقق بصري لبناء ١٣٣: الشيب في الفراغ تحت الفقاعة، والكبسولة والقايمة مايتلاقوش.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/widgets.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/message_context_menu.dart';
import '_harness.dart';

final rx = ValueNotifier<Map<int, List<Map<String, dynamic>>>>({});

Map<String, dynamic> msg(int id, String name, String text, {bool mine = false, int mins = 3}) => {
      'id': id,
      'conv_id': 7,
      'sender_id': mine ? 'me' : 'u$id',
      'sender_name': name,
      'sender_plan': 'free',
      'text': text,
      'deleted': false,
      'created_at': DateTime.now().subtract(Duration(minutes: mins)).toIso8601String(),
    };

Widget bubbleFor(Map<String, dynamic> m, bool mine, BuildContext ctx) {
  final rows = rx.value[m['id']] ?? const <Map<String, dynamic>>[];
  final counts = rxCounts(rows);
  final mineRx = rxMine(rows, 'me');
  final mm = Map<String, dynamic>.from(m)
    ..['message_reactions'] = rows
    ..['rx'] = counts
    ..['my_rx'] = mineRx;
  void toggle(String e) {
    final all = Map<int, List<Map<String, dynamic>>>.from(rx.value);
    final rows2 = List<Map<String, dynamic>>.from(all[m['id']] ?? const [])..removeWhere((r) => r['user_id'] == 'me');
    if (mineRx != e) rows2.add({'emoji': e, 'user_id': 'me'});
    all[m['id']] = rows2;
    rx.value = all;
  }

  return Bubble(
    m: mm,
    mine: mine,
    showName: !mine,
    onLong: () {},
    onReact: toggle,
    onLongRect: (r) async {
      final pick = await showMessageContextMenu(ctx,
          anchor: r,
          mine: mine,
          hasText: true,
          bubble: Bubble(m: mm, mine: mine, showName: !mine, onLong: () {}));
      if (pick != null && pick.startsWith('react:')) toggle(pick.substring(6));
    },
  );
}

Widget composer() => Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), shape: BoxShape.circle),
          child: Icon(Icons.attach_file_rounded, size: 21, color: Colors.white.withValues(alpha: .5)),
        ),
        const SizedBox(width: 6),
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), shape: BoxShape.circle),
          child: Icon(Icons.emoji_emotions_outlined, size: 21, color: Colors.white.withValues(alpha: .5)),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(
          height: 44,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(22)),
          child: Text('اكتب رسالة', style: TextStyle(fontFamily: kAppFont, fontSize: 14, color: Colors.white.withValues(alpha: .45))),
        )),
        const SizedBox(width: 8),
        const PlaneSendButton(onSend: null, active: false),
      ]),
    );

Widget screen(BuildContext ctx) => Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(children: [
              Icon(Icons.arrow_forward_rounded, size: 22, color: Colors.white.withValues(alpha: .85)),
              const SizedBox(width: 10),
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: kSlate.withValues(alpha: .18), shape: BoxShape.circle, border: Border.all(color: kSlate.withValues(alpha: .35))),
                child: Center(child: Text('ر', style: TextStyle(fontFamily: kAppFont, fontWeight: FontWeight.w700, color: kSlate, fontSize: 14))),
              ),
              const SizedBox(width: 10),
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('روم المذاكرة', style: TextStyle(fontFamily: kAppFont, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                Text('٥ أعضاء', style: TextStyle(fontFamily: kAppFont, fontSize: 11.5, color: Colors.white.withValues(alpha: .45))),
              ]),
            ]),
          ),
          Expanded(
            child: ValueListenableBuilder<Map<int, List<Map<String, dynamic>>>>(
              valueListenable: rx,
              builder: (c, _, __) => ListView(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                children: [
                  bubbleFor(msg(101, 'محمود', 'هوصل بعد ربع ساعة', mins: 9), false, c),
                  bubbleFor(msg(102, 'سلمى', 'الملخص في الملف اللي بعتّه، لو حاجة مش واضحة قولوا لي وأنا أشرحها تاني بالتفصيل', mins: 6), false, c),
                  bubbleFor(msg(103, 'أنا', 'تمام، أنا جاي', mine: true, mins: 4), true, c),
                  bubbleFor(msg(104, 'كريم', 'خلينا نتقابل قدام المكتبة', mins: 2), false, c),
                  bubbleFor(msg(105, 'أنا', 'ماشي', mine: true, mins: 1), true, c),
                ],
              ),
            ),
          ),
          composer(),
        ]),
      ),
    );

void main() {
  testWidgets('fix 133 check', (tester) async {
    await loadPreviewFonts();
    final em = FontLoader('Emoji');
    em.addFont(Future.value(ByteData.sublistView(File('/usr/lib/firefox-esr/fonts/TwemojiMozilla.ttf').readAsBytesSync())));
    await em.load();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Directory('/tmp/f133').createSync(recursive: true);

    late BuildContext innerCtx;
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: () {
            final b = harnessTheme();
            return b.copyWith(textTheme: b.textTheme.apply(fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Sans', 'Emoji']));
          }(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: AppBackground(child: Builder(builder: (c) {
              innerCtx = c;
              return screen(c);
            })),
          ),
        ),
      ),
    ));

    Future<void> grab(String name) async {
      await tester.runAsync(() async {
        final rb = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await rb.toImage(pixelRatio: 2.0);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/f133/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    for (var f = 0; f < 6; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await grab('01_plain');
    for (final t in ['هوصل بعد ربع ساعة', 'الملخص في الملف اللي بعتّه، لو حاجة مش واضحة قولوا لي وأنا أشرحها تاني بالتفصيل', 'تمام، أنا جاي', 'خلينا نتقابل قدام المكتبة', 'ماشي']) {
      final r = tester.getRect(find.text(t));
      // ignore: avoid_print
      print('PLAIN ${t.substring(0, t.length > 12 ? 12 : t.length)} top=${r.top.toStringAsFixed(1)} bottom=${r.bottom.toStringAsFixed(1)} left=${r.left.toStringAsFixed(1)} right=${r.right.toStringAsFixed(1)}');
    }

    rx.value = {
      102: [
        {'emoji': '🔥', 'user_id': 'me'},
        {'emoji': '🔥', 'user_id': 'u101'},
      ],
      103: [
        {'emoji': '😂', 'user_id': 'u102'},
      ],
    };
    for (var f = 0; f < 8; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await grab('02_chips');
    for (final t in ['هوصل بعد ربع ساعة', 'الملخص في الملف اللي بعتّه، لو حاجة مش واضحة قولوا لي وأنا أشرحها تاني بالتفصيل', 'تمام، أنا جاي', 'خلينا نتقابل قدام المكتبة', 'ماشي']) {
      final r = tester.getRect(find.text(t));
      // ignore: avoid_print
      print('CHIP  ${t.substring(0, t.length > 12 ? 12 : t.length)} top=${r.top.toStringAsFixed(1)} bottom=${r.bottom.toStringAsFixed(1)} left=${r.left.toStringAsFixed(1)} right=${r.right.toStringAsFixed(1)}');
    }
    for (final e in find.byType(RxChip).evaluate()) {
      final b = e.renderObject as RenderBox;
      final o = b.localToGlobal(Offset.zero);
      // ignore: avoid_print
      print('RXCHIP top=${o.dy.toStringAsFixed(1)} bottom=${(o.dy + b.size.height).toStringAsFixed(1)} left=${o.dx.toStringAsFixed(1)} right=${(o.dx + b.size.width).toStringAsFixed(1)}');
    }

    Future<void> openMenu(String label, String shot) async {
      await tester.longPress(find.text(label));
      for (var f = 0; f < 10; f++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await grab(shot);
      final open = find.text('نسخ').evaluate().isNotEmpty;
      // ignore: avoid_print
      print('MENU_OPEN=$open shot=$shot');
      await tester.tapAt(const Offset(50, 400));
      for (var f = 0; f < 12; f++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await openMenu('هوصل بعد ربع ساعة', '03_menu_top');
    await openMenu('الملخص في الملف اللي بعتّه، لو حاجة مش واضحة قولوا لي وأنا أشرحها تاني بالتفصيل', '06_menu_long');
    await openMenu('خلينا نتقابل قدام المكتبة', '04_menu_mid');
    await openMenu('ماشي', '05_menu_bottom');
    // ignore: avoid_print
    print('DONE');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
