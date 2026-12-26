import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/moments.dart';
import 'package:app/widgets.dart';

/// يحمّل خطوط التطبيق الحقيقية + خط أيقونات Material قبل الرندر،
/// عشان النص والأيقونات تطلع زي التطبيق مش مربعات خط الاختبار.
Future<void> loadRealFonts() async {
  const families = {
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf'],
    'Changa': ['assets/fonts/Changa-Regular.ttf', 'assets/fonts/Changa-Bold.ttf'],
    'Plus Jakarta Sans': [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final path in e.value) {
      final f = File(path);
      if (!f.existsSync()) continue;
      final bytes = f.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
  final icons = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

void main() {
  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget child, {
    Brightness b = Brightness.dark,
    Size size = const Size(420, 260),
    Future<void> Function(WidgetTester)? after,
  }) async {
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(b, step: 2),
      home: Scaffold(
        body: Center(child: child),
      ),
    ));
    if (after != null) await after(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/$name.png'),
    );
  }

  testWidgets('v233 shots', (tester) async {
    await loadRealFonts();
    // 1) bell off / on with badge
    await shot(
      tester,
      'bell',
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        BellToggle(on: false, onTap: () {}),
        const SizedBox(width: 24),
        BellToggle(on: true, onTap: () {}, badge: 3),
      ]),
      after: (t) async {
        await t.pump(const Duration(milliseconds: 900));
      },
    );

    // 2) like: idle and mid-burst
    await shot(
      tester,
      'like',
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        LikeBurst(liked: false, onTap: () {}),
        const SizedBox(width: 30),
        LikeBurst(liked: true, onTap: () {}),
      ]),
      after: (t) async {
        await t.pump(const Duration(milliseconds: 200));
      },
    );

    // 3) code boxes, wrong code
    await shot(
      tester,
      'code',
      CodeBoxes(
        controller: TextEditingController(text: '1234'),
        error: true,
      ),
      after: (t) async {
        await t.pump(const Duration(milliseconds: 120));
      },
    );

    // 4) copy morph in its pill, done state
    await shot(
      tester,
      'copy',
      Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF232326),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: const Color(0x26FFFFFF)),
        ),
        child: const Center(
          child: CopyMorph(
            done: true,
            label: 'نسخ الرابط',
            doneLabel: 'تم النسخ',
            iconSize: 18,
            color: Color(0xFF9A9AA1),
            doneColor: kMoment,
            style: TextStyle(fontSize: 14, height: 1.2, color: Color(0xFF9A9AA1)),
          ),
        ),
      ),
      after: (t) async {
        await t.pump(const Duration(milliseconds: 600));
      },
    );

    // 5) Orbit Pair loader at three sizes
    await shot(
      tester,
      'loader',
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        DairaLoader(size: 20, color: Colors.white),
        const SizedBox(width: 26),
        DairaLoader(size: 34, color: Colors.white),
        const SizedBox(width: 26),
        DairaLoader(size: 72, color: Colors.white),
      ]),
      after: (t) async {
        await t.pump(const Duration(milliseconds: 420));
      },
    );

    // 6) same loader on the light theme
    await shot(
      tester,
      'loader-light',
      const DairaLoader(size: 72, color: Color(0xFF14181F)),
      b: Brightness.light,
      after: (t) async {
        await t.pump(const Duration(milliseconds: 420));
      },
    );

    // 7) send button mid-flight
    await shot(
      tester,
      'plane',
      PlaneSendButton(onSend: () {}),
      after: (t) async {
        await t.tap(find.byType(PlaneSendButton));
        await t.pump(const Duration(milliseconds: 260));
      },
    );
  });
}
