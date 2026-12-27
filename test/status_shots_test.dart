import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

const Color _gold = Color(0xFFE0A63C);

class _FakeApi extends Api {
  @override
  Future<int> notifUnread() async => 0;
}

class _State extends AppState {
  final _fake = _FakeApi();
  _State() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240};
    ready = true;
  }
  @override
  Api get api => _fake;
}

class _Person {
  const _Person(this.name, this.color, this.fresh, {this.photo, this.count = 1, this.seen = 0});
  final String name;
  final Color color;
  final bool fresh;
  final String? photo;
  final int count;
  final int seen;
}

const _people = [
  _Person('سارة علي', Color(0xFFB4447A), true, photo: 'assets/assistant_avatar.png', count: 3, seen: 1),
  _Person('يوسف حسن', Color(0xFF3F6E8C), true, count: 2, seen: 0),
  _Person('سلمى محمد', Color(0xFF7A5AA8), false, photo: 'assets/assistant_avatar.png'),
  _Person('مصطفى كامل', Color(0xFF9A6B3F), true),
];


/// حلقة مقسّمة بعدد الحالات: كل جزء ذهبي (جديدة) أو رمادي (متشافة).
class _CountRing extends CustomPainter {
  _CountRing({required this.count, required this.seen});
  final int count;
  final int seen;
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.5;
    final rect = Rect.fromLTWH(stroke / 2 + 1, stroke / 2 + 1, size.width - stroke - 2, size.height - stroke - 2);
    if (count <= 1) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = seen >= 1 ? Colors.white.withValues(alpha: .35) : _gold;
      canvas.drawArc(rect, 0, 6.2831, false, p);
      return;
    }
    final gap = 0.16;
    final sweep = (6.2831 - gap * count) / count;
    for (var i = 0; i < count; i++) {
      final start = -1.5708 + i * (sweep + gap);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = i < (count - seen) ? _gold : Colors.white.withValues(alpha: .32);
      canvas.drawArc(rect, start, sweep, false, p);
    }
  }
  @override
  bool shouldRepaint(covariant _CountRing old) => old.count != count || old.seen != seen;
}

Widget _avatar(_Person p, double size) {
  if (p.photo != null) {
    return ClipOval(
      child: Image.asset(p.photo!, width: size, height: size, fit: BoxFit.cover),
    );
  }
  return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [p.color, p.color.withValues(alpha: .55)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        p.name.characters.first,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * .38,
          fontWeight: FontWeight.w800,
          fontFamily: kAppFont, fontFamilyFallback: kAppFallback,
        ),
      ),
    );
}

/// ١: دايرة بحلقة ذهبية رفيعة + الاسم تحتها.
Widget _v1() => SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _item('حالتي', const _Person('أنا', Color(0xFF2B3446), false), add: true, ring: false),
          for (final p in _people) _item(p.name.split(' ').first, p, ring: p.fresh),
        ],
      ),
    );

Widget _item(String label, _Person p, {bool ring = true, bool add = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: ring ? Border.all(color: _gold, width: 2) : null,
            ),
            child: Stack(
              children: [
                _avatar(p, 58),
                if (add)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF111620), width: 2),
                      ),
                      child: const Icon(Icons.add_rounded, size: 13, color: Color(0xFF14171F)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 11, color: kCream, fontWeight: FontWeight.w700)),
        ],
      ),
    );

/// ٢: كبسولات زجاجية أفقية: صورة + اسم + عدد الحالات.
Widget _v2() => SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final p in [_people[0], _people[1], _people[3], _people[2]])
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                    color: p.fresh ? _gold.withValues(alpha: .8) : Colors.white.withValues(alpha: .16)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _avatar(p, 40),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(p.name.split(' ').first,
                        style: const TextStyle(
                            fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 12.5, color: kCream, fontWeight: FontWeight.w800)),
                    Text(p.fresh ? '٣ حالات' : 'شوهدت',
                        style: TextStyle(
                            fontFamily: kAppFont, fontFamilyFallback: kAppFallback,
                            fontSize: 10.5,
                            color: p.fresh ? _gold : kCream.withValues(alpha: .55))),
                  ],
                ),
              ]),
            ),
        ],
      ),
    );

/// ٣: حلقة مقسّمة (segments) زي إنستجرام بس ذهبي.
Widget _v3() => SizedBox(
      height: 100,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final p in _people)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: CustomPaint(
                    painter: _SegRing(fresh: p.fresh),
                    child: Center(child: _avatar(p, 58)),
                  ),
                ),
                const SizedBox(height: 5),
                Text(p.name.split(' ').first,
                    style: const TextStyle(
                        fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 11, color: kCream, fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      ),
    );

class _SegRing extends CustomPainter {
  _SegRing({required this.fresh});
  final bool fresh;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = fresh ? _gold : Colors.white.withValues(alpha: .25);
    canvas.drawArc(rect, 0, 6.2831, false, base);
    if (fresh) {
      final gap = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFF111620);
      for (final a in [0.9, 2.0, 3.1, 4.2, 5.3]) {
        canvas.drawArc(rect, a, 0.22, false, gap);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SegRing old) => old.fresh != fresh;
}

Widget _viewer() => Container(
      color: const Color(0xFF0B0F16),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              child: Row(children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == 0
                            ? _gold
                            : (i == 1 ? Colors.white : Colors.white.withValues(alpha: .25)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Row(children: [
                _avatar(_people[0], 34),
                const SizedBox(width: 9),
                nameWithBadge('سارة علي',
                    kind: 'verified',
                    style: const TextStyle(
                        fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 13, color: kCream, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Text('من ٣ ساعات',
                    style: TextStyle(fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 11, color: kCream.withValues(alpha: .6))),
                const Spacer(),
                Icon(Icons.more_horiz_rounded, color: kCream.withValues(alpha: .8)),
              ]),
            ),
            const Expanded(
              child: Center(
                child: Text('الحالة بتتعرض هنا\n(صورة أو نص على خلفية لون)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 14, color: kCream, height: 1.7)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: Row(children: [
                Expanded(
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: Colors.white.withValues(alpha: .16)),
                    ),
                    child: Row(children: [
                      Text('رد على الحالة…',
                          style: TextStyle(
                              fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 12.5, color: kCream.withValues(alpha: .55))),
                    ]),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: _gold.withValues(alpha: .18), shape: BoxShape.circle),
                  child: const Icon(Icons.visibility_rounded, size: 19, color: _gold),
                ),
              ]),
            ),
          ],
        ),
      ),
    );

Future<void> _shot(WidgetTester tester, Widget child, String name) async {
  await loadPreviewFonts();
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: _State()..prefs = (await SharedPreferences.getInstance()),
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
        home: AppBackground(child: child),
      ),
    ),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}


/// الشكل النهائي: كروت رأسية ٢:٣ (صورة فوق، معاينة النص في النص، الاسم تحت).
Widget _cards() {
  Widget card(_Person p, String text, List<Color> bg) => Container(
        width: 108,
        height: 168,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(colors: bg, begin: Alignment.topCenter, end: Alignment.bottomCenter),
          border: Border.all(color: Colors.white.withValues(alpha: .10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: CustomPaint(
                painter: _CountRing(count: p.count, seen: p.seen),
                child: Center(child: _avatar(p, 34)),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Text(
                text.length > 34 ? '${text.substring(0, 34).trimRight()}…' : text,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.start,
                textDirection: TextDirection.rtl,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 11,
                  height: 1.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              p.name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 11,
                color: Colors.white.withValues(alpha: .92),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  return SizedBox(
    height: 178,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        card(_people[0], 'خلصت مراجعة الأحياء أخيرًا، مين جاي معايا؟', [const Color(0xFF8A6A2E), const Color(0xFF3A2E14)]),
        card(_people[1], 'مذاكرة من ٨ لـ١٠ بالليل في غرفة الرياضة', [const Color(0xFF2C3444), const Color(0xFF14171F)]),
        // أضف حالة
        Container(
          width: 108,
          height: 168,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0xFF1B2130),
            border: Border.all(color: Colors.white.withValues(alpha: .10)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _gold.withValues(alpha: .16),
                  border: Border.all(color: _gold, width: 1.5),
                ),
                child: const Icon(Icons.add_rounded, color: _gold, size: 24),
              ),
              const SizedBox(height: 10),
              const Text('أضف حالة',
                  style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 11.5,
                      color: kCream,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('strip v1', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(720, 300);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _shot(t, Column(mainAxisAlignment: MainAxisAlignment.center, children: [_v1()]), 'status_v1');
  });
  testWidgets('strip v2', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(720, 260);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _shot(t, Column(mainAxisAlignment: MainAxisAlignment.center, children: [_v2()]), 'status_v2');
  });
  testWidgets('strip v3', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(720, 280);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _shot(t, Column(mainAxisAlignment: MainAxisAlignment.center, children: [_v3()]), 'status_v3');
  });
  testWidgets('cards', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(760, 400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _shot(t, Column(mainAxisAlignment: MainAxisAlignment.center, children: [_cards()]), 'status_cards');
  });
  testWidgets('viewer', (t) async {
    await loadPreviewFonts();
    gGlass.value = true;
    t.view.physicalSize = const Size(720, 1440);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _shot(t, _viewer(), 'status_viewer');
  });
}
