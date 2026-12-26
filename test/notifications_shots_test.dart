import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/notifications.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': 'بذاكر باكوريا.',
    'points': 86,
    'photo': null,
    'verified_kind': 'owner',
  };
  return s;
}

String ago(int hours) =>
    DateTime.now().subtract(Duration(hours: hours)).toIso8601String();

final items = <Map<String, dynamic>>[
  {
    'id': 1,
    'kind': 'message',
    'title': 'سارة علي',
    'body': 'عايزة أعرف موعد المراجعة بكرة؟',
    'read': false,
    'created_at': ago(0),
    'actor': {'id': 2, 'name': 'سارة علي', 'verified_kind': 'verified'},
  },
  {
    'id': 2,
    'kind': 'group_message',
    'title': 'جروب باكوريا',
    'body': 'يوسف محمود: تمام، هجيب الملخصات معايا.',
    'read': false,
    'created_at': ago(1),
    'actor': {'id': 3, 'name': 'يوسف محمود', 'verified_kind': 'owner'},
  },
  {
    'id': 3,
    'kind': 'news',
    'title': 'تحديث المنصة',
    'body': 'فيه تحسينات جديدة في شاشة المذاكرة، جرّبها وقولنا رأيك.',
    'read': true,
    'created_at': ago(6),
    'actor': {'id': 4, 'name': 'منة الله', 'verified_kind': 'verified'},
  },
  {
    'id': 4,
    'kind': 'booking',
    'title': 'طلب حجز جديد',
    'body': 'فيه طلب حجز يوم ٢٨/١٢ ٧:٣٠ م في ملعب النادي. راجعه وأكده أو ارفضه.',
    'read': true,
    'created_at': ago(20),
    'actor': null,
  },
  {
    'id': 5,
    'kind': 'friend_accepted',
    'title': 'طلب الصداقة اتقبل',
    'body': 'أحمد طارق قبل طلب صداقتك',
    'read': true,
    'created_at': ago(30),
    'actor': {'id': 5, 'name': 'أحمد طارق', 'verified_kind': ''},
  },
];

void main() {
  testWidgets('notification shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    Future<void> shot(String name) async {
      final b =
          t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pump({Brightness brightness = Brightness.dark}) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 60));
      await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: fakeState(),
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
            home: Scaffold(
              backgroundColor: brightness == Brightness.dark
                  ? const Color(0xFF0B0E13)
                  : const Color(0xFFF2EDE2),
              body: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => NotificationTile(
                  n: items[i],
                  unread: items[i]['read'] != true,
                  onTap: () {},
                  onLongPress: () {},
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
    }

    await pump();
    await shot('notifications_badges_dark');
    await pump(brightness: Brightness.light);
    await shot('notifications_badges_light');
  });
}
