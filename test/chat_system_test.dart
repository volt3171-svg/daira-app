import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/chat.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

Widget dayChip(String label) => Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2330).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF9AA3B2))),
      ),
    );

Widget sysLine(String label) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
        child: Text(label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA3B2), height: 1.4)),
      ),
    );

void main() {
  testWidgets('group chat: date separators + system lines', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1170, 2100);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    Map<String, dynamic> msg(String text, String name, String id) =>
        {'text': text, 'sender_name': name, 'sender_id': id, 'created_at': DateTime.now().toIso8601String(), 'id': 1};

    await t.pumpWidget(RepaintBoundary(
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
            body: ChatWallpaper(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  children: [
                    ChatDayChip(when: DateTime.now().subtract(const Duration(days: 1))),
                    const ChatSysLine(text: 'سارة خرجت من المحادثة'),
                    Bubble(m: msg('ماشي نتقابل بكرة الساعة ٦', 'سارة', 'u2'), mine: false, showName: true, onLong: () {}),
                    Bubble(m: msg('تمام، هجيب معايا الملخص', 'عبدالرحمن', 'me'), mine: true, showName: false, onLong: () {}),
                    ChatDayChip(when: DateTime.now()),
                    const ChatSysLine(text: 'محمد انضم للمحادثة'),
                    Bubble(m: msg('أهلاً محمد معانا', 'عبدالرحمن', 'me'), mine: true, showName: false, onLong: () {}),
                    Bubble(m: msg('شكراً يا شباب', 'محمد', 'u3'), mine: false, showName: true, onLong: () {}),
                    const ChatSysLine(text: 'تم تثبيت رسالة'),
                    Bubble(m: msg('الملخص في المرفقات', 'سارة', 'u2'), mine: false, showName: true, onLong: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chat_system.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
