import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 'me',
    'name': 'ABDO AHMED',
    'username': 'just',
    'photo': null,
    'verified_kind': '',
  };
  return s;
}

Map<String, dynamic> msg(String text, {String id = 'u2', String name = 'سارة علي', bool mine = false}) => {
      'id': text.hashCode,
      'text': text,
      'sender_id': mine ? 'me' : id,
      'sender_name': mine ? 'ABDO AHMED' : name,
      'sender_photo': null,
      'sender_verified': '',
      'sender_plan': '',
      'created_at': DateTime.now().toIso8601String(),
      'deleted': false,
    };

Widget rowOf(Map<String, dynamic> m, bool mine) => ChatMsgRow(
      mine: mine,
      photo: m['sender_photo'],
      name: '${m['sender_name']}',
      senderId: m['sender_id'],
      child: Bubble(
        m: m,
        mine: mine,
        showName: !mine,
        onLong: () {},
      ),
    );

Widget app(Widget child, AppState s, {Brightness brightness = Brightness.dark}) =>
    ChangeNotifierProvider<AppState>.value(
      value: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(brightness: brightness),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );

void main() {
  testWidgets('chat avatar shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(822, 1784);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pumpChat(Brightness brightness, {double w = 411, double h = 892}) async {
      t.view.physicalSize = Size(w * 2, h * 2);
      final s = fakeState();
      final rows = [
        rowOf(msg('السلام عليكم، هتيجي المذاكرة النهاردة في المكتبة؟'), false),
        rowOf(msg('أيوة جاي، هجيب معايا الملخص.'), true),
        rowOf(msg('تمام جدًا، أنا كمان هجيب الأسئلة اللي حليتها.', name: 'يوسف محمود', id: 'u3'), false),
        rowOf(msg('ممكن نبدأ الساعة ٥؟'), true),
        rowOf(msg('الساعة ٥ مناسب جدًا 👌', name: 'منة الله', id: 'u4'), false),
      ];
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 60));
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: app(
          Scaffold(
            appBar: AppBar(title: const Text('مذاكرة الأحياء')),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              children: rows,
            ),
          ),
          s,
          brightness: brightness,
        ),
      ));
      await t.pump(const Duration(milliseconds: 350));
    }

    await pumpChat(Brightness.dark);
    await shot('chat_avatars_dark');

    await pumpChat(Brightness.light);
    await shot('chat_avatars_light');

    await pumpChat(Brightness.dark, w: 360, h: 740);
    await shot('chat_avatars_360');
  });
}
