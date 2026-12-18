import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

Widget wrap(Widget child) => RepaintBoundary(
      key: const ValueKey('shot'),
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
        home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: child)),
      ),
    );

Widget avatar(String letter, double size, Color bg) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(letter,
          style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w800, color: Colors.white)),
    );

Widget roundBtn(IconData icon, String label, Color bg, Color fg, {double size = 74}) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, color: fg, size: size * 0.44),
        ),
        const SizedBox(height: 10),
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kCream)),
      ],
    );

Widget smallBtn(IconData icon, String label, {bool active = false}) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: active ? kPink.withValues(alpha: 0.22) : Colors.white.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: active ? kPink : kCream, size: 24),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 11.5, color: kCream.withValues(alpha: 0.85))),
      ],
    );

void main() {
  testWidgets('مكالمة جاية', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    await t.pumpWidget(wrap(Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B2030), Color(0xFF0E1119), Color(0xFF06080D)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 42),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.keyboard_arrow_down_rounded, color: kCream.withValues(alpha: 0.7)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text('مكالمة صوتية',
                        style: TextStyle(fontSize: 12.5, color: kCream, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 24),
                ],
              ),
              const Spacer(),
              avatar('م', 168, const Color(0xFF1F8FD6)),
              const SizedBox(height: 26),
              const Text('medo',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kCream)),
              const SizedBox(height: 8),
              Text('@abdulrahman',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 14, color: kCream.withValues(alpha: 0.55))),
              const SizedBox(height: 6),
              Text('بيكلمك دلوقتي',
                  style: TextStyle(fontSize: 14.5, color: kCream.withValues(alpha: 0.62))),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  roundBtn(Icons.call_end_rounded, 'رفض', kDanger, Colors.white),
                  roundBtn(Icons.call_rounded, 'رد', kPink, const Color(0xFF14171F)),
                ],
              ),
              const SizedBox(height: 26),
              Text('المكالمة بين الأعضاء في دايرة، ومش بتستهلك من رصيدك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: kCream.withValues(alpha: 0.42))),
            ],
          ),
        ),
      ),
    )));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'call_incoming');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('جوه المكالمة', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    Widget tile(String letter, String name, Color bg, {bool muted = false}) => Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              avatar(letter, 64, bg),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (muted) ...[
                    Icon(Icons.mic_off_rounded, size: 14, color: kDanger),
                    const SizedBox(width: 4),
                  ],
                  Text(name,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: kCream)),
                ],
              ),
            ],
          ),
        );

    await t.pumpWidget(wrap(Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B2030), Color(0xFF0E1119), Color(0xFF06080D)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 34),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: kPink.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('12:04',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w800, color: kPink)),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('شلة المذاكرة · 4 معاك',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700, color: kCream)),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: kCream.withValues(alpha: 0.7)),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: tile('م', 'medo', const Color(0xFF1F8FD6))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: tile('ن', 'نور', const Color(0xFF8B5CF6), muted: true)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: tile('ك', 'كريم', const Color(0xFF0EA5A5))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: tile('أ', 'أنت', const Color(0xFF4353C9), muted: true)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  smallBtn(Icons.mic_off_rounded, 'المايك', active: true),
                  smallBtn(Icons.volume_up_rounded, 'السماعة', active: true),
                  smallBtn(Icons.chat_bubble_outline_rounded, 'الشات'),
                  roundBtn(Icons.call_end_rounded, 'خروج', kDanger, Colors.white, size: 66),
                ],
              ),
            ],
          ),
        ),
      ),
    )));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'call_incall');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
