// معاينة الرياكشن المدمج على شاشة الشات الحقيقية (الفقاعات والقايمة والشيب من ويدجتس التطبيق نفسها).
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

final rxRows = ValueNotifier<List<Map<String, dynamic>>>([]);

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

Widget bubbleFor(Map<String, dynamic> m, bool mine, BuildContext ctx) {
  final rows = m['id'] == 104 ? rxRows.value : const <Map<String, dynamic>>[];
  final rx = rxCounts(rows);
  final my = rxMine(rows, 'me');
  final mm = Map<String, dynamic>.from(m)
    ..['message_reactions'] = rows
    ..['rx'] = rx
    ..['my_rx'] = my;
  return Bubble(
    m: mm,
    mine: mine,
    showName: !mine,
    onLong: () {},
    onReact: (e) {
      final rows = List<Map<String, dynamic>>.from(rxRows.value)..removeWhere((r) => r['user_id'] == 'me');
      if (my != e) rows.add({'emoji': e, 'user_id': 'me'});
      rxRows.value = rows;
    },
    onLongRect: (r) async {
      final pick = await showMessageContextMenu(ctx,
          anchor: r,
          mine: mine,
          hasText: true,
          bubble: Bubble(m: mm, mine: mine, showName: !mine, onLong: () {}));
      if (pick != null && pick.startsWith('react:')) {
        final e = pick.substring(6);
        final rows = List<Map<String, dynamic>>.from(rxRows.value)..removeWhere((x) => x['user_id'] == 'me');
        if (my != e) rows.add({'emoji': e, 'user_id': 'me'});
        rxRows.value = rows;
      }
    },
  );
}

Widget screen(BuildContext ctx) => Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(children: [
          // هيدر الشات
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
            child: ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: rxRows,
              builder: (c, _, __) => ListView(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                children: [
                  bubbleFor(msg(101, 'محمود', 'هوصل بعد ربع ساعة', mins: 9), false, c),
                  bubbleFor(msg(102, 'سلمى', 'خدوا بالكم من ميعاد المحاضرة', mins: 6), false, c),
                  bubbleFor(msg(103, 'أنا', 'تمام، أنا جاي', mine: true, mins: 4), true, c),
                  bubbleFor(msg(104, 'كريم', 'الملخص في الملف اللي بعتّه', mins: 2), false, c),
                ],
              ),
            ),
          ),
          composer(),
        ]),
      ),
    );

void main() {
  testWidgets('rx preview', (tester) async {
    await loadPreviewFonts();
    final em = FontLoader('Emoji');
    em.addFont(Future.value(ByteData.sublistView(File('/usr/lib/firefox-esr/fonts/TwemojiMozilla.ttf').readAsBytesSync())));
    await em.load();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Directory('/tmp/rx_shot').createSync(recursive: true);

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

    var i = 0;
    final from = int.parse(Platform.environment['RX_FROM'] ?? '0');
    final to = int.parse(Platform.environment['RX_TO'] ?? '9999');
    Future<void> grab() async {
      final n = i++;
      if (n < from || n > to) return;
      await tester.runAsync(() async {
        final rb = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await rb.toImage(pixelRatio: 1.0);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/rx_shot/f${n.toString().padLeft(3, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    // ٠–٦٠٠ مللي: الشات عادي
    for (var f = 0; f < 10; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }

    // ضغطة طويلة على رسالة كريم
    final target = find.text('الملخص في الملف اللي بعتّه');
    final g = await tester.startGesture(tester.getCenter(target));
    for (var f = 0; f < 14; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }
    await g.up();
    for (var f = 0; f < 12; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }

    // اختيار 🔥 من الشريط
    await tester.tap(find.text('🔥').last);
    for (var f = 0; f < 10; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }

    // مستخدم تاني عمل نفس الرياكشن (العدد يبقى ٢)
    rxRows.value = [...rxRows.value, {'emoji': '🔥', 'user_id': 'u101'}];
    for (var f = 0; f < 8; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }

    // دوسة على الشيب: بيتشال
    await tester.tap(find.byType(RxChip).last);
    for (var f = 0; f < 10; f++) {
      await tester.pump(const Duration(milliseconds: 50));
      await grab();
    }
    // ignore: avoid_print
    print('RX_FRAMES=$i');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
