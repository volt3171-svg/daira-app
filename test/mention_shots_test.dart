import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/mention.dart';
import 'package:app/screens/daira_tab.dart';
import '_harness.dart';

AppState fakeState() {
  final s = AppState();
  s.me = {
    'id': 1,
    'name': 'عبدالرحمن',
    'username': 'abdoahmed',
    'bio': '',
    'points': 86,
    'photo': null,
    'verified_kind': 'owner',
  };
  return s;
}

void main() {
  testWidgets('mention shots', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(720, 1480);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    final post = {
      'id': 3,
      'body': 'يا @sara و @youssef أنا خلصت مراجعة الأحياء، مين جاي معايا؟',
      'images': <String>[],
      'created_at': DateTime.now().toIso8601String(),
      'author': {'id': 2, 'name': 'سارة علي', 'photo': null, 'verified_kind': 'verified'},
      'likes': 12,
      'comments': 2,
      'shares': 0,
      'liked': false,
    };

    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Widget app(Widget child) => RepaintBoundary(
          key: const ValueKey('shot'),
          child: ChangeNotifierProvider<AppState>.value(
            value: fakeState(),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: harnessTheme(),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Scaffold(
                backgroundColor: const Color(0xFF0B0E13),
                body: child,
              ),
            ),
          ),
        );

    // ١) بوست فيه منشن
    await t.pumpWidget(app(ListView(
      padding: const EdgeInsets.all(12),
      children: [PostCard(post: post)],
    )));
    await t.pump(const Duration(milliseconds: 300));
    await shot('mention_post');

    // ٢) قائمة الاقتراحات وهي مكتوب @
    final ctrl = TextEditingController(text: '@s');
    final field = TextEditingController(text: 'يا @s');
    final mention = MentionController((q) async => [
          {
            'id': 2,
            'name': 'سارة علي',
            'username': 'sara',
            'photo': null,
            'verified_kind': 'verified',
          },
          {
            'id': 3,
            'name': 'يوسف محمود',
            'username': 'youssef',
            'photo': null,
            'verified_kind': 'owner',
          },
          {
            'id': 4,
            'name': 'سلمى حسن',
            'username': 'salma',
            'photo': null,
            'verified_kind': '',
          },
        ]);
    mention.update(field.text, const TextSelection.collapsed(offset: 5));
    await t.pumpWidget(app(Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          const Spacer(),
          MentionSuggestions(controller: mention, field: field),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1F2A),
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: field,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'اكتب حاجة...',
              ),
            ),
          ),
          const SizedBox(height: 200),
        ],
      ),
    )));
    await t.pump(const Duration(milliseconds: 400));
    await shot('mention_suggestions');
    ctrl.dispose();
    mention.dispose();
  });
}
