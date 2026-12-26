import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/auth.dart';
import 'package:app/strings.dart';
import '_harness.dart';

double _seg(double t, double start, double len) => ((t - start) / len).clamp(0.0, 1.0);

Widget _enter({required double p, required Widget child, double rise = 18, bool scaleIn = false, double from = 0.94}) {
  final e = Curves.easeOutCubic.transform(p);
  Widget w = child;
  if (scaleIn) w = Transform.scale(scale: from + (1 - from) * Curves.easeOutBack.transform(p), child: w);
  return Opacity(
    opacity: e,
    child: Transform.translate(offset: Offset(0, rise * (1 - e)), child: w),
  );
}

InputDecoration _dec(BuildContext context, String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13.5, color: Theme.of(context).hintColor.withValues(alpha: .75), fontWeight: FontWeight.w400),
      filled: true,
      fillColor: cardColorOf(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: kSlate.withValues(alpha: .6), width: 1.4)),
    );

Widget _label(BuildContext context, String v) => Padding(
      padding: const EdgeInsets.only(bottom: 7, right: 4, left: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Theme.of(context).hintColor)),
      ),
    );

Widget _field(BuildContext context, String hint, {bool pw = false}) =>
    TextField(readOnly: true, obscureText: pw, textDirection: TextDirection.ltr, decoration: _dec(context, hint));

/// جسم شاشة الدخول. كل عنصر بياخد نسبة ظهوره من المفهوم.
Widget _body(BuildContext context, int concept, double t) {
  final t0 = Theme.of(context);
  Widget mark(double p, {bool spin = false}) {
    final e = spin ? Curves.easeOutQuart.transform(p) : Curves.easeOutBack.transform(p);
    return Opacity(
      opacity: Curves.easeOut.transform((p * 2).clamp(0.0, 1.0)),
      child: Transform.rotate(
        angle: spin ? (1 - e) * -math.pi : (1 - Curves.easeOutCubic.transform(p)) * -0.14,
        child: Transform.scale(scale: spin ? 0.55 + 0.45 * e : 0.86 + 0.14 * e, child: const DairaMark(size: 90)),
      ),
    );
  }

  final header = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 34),
    Center(child: mark(_seg(t, concept == 0 ? 0.00 : 0.00, concept == 0 ? 0.18 : 0.30), spin: concept == 1)),
    const SizedBox(height: 20),
    const Center(child: Text('دايرة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.1))),
    const SizedBox(height: 8),
    Center(child: Text(T('youth_invite_only'), style: TextStyle(fontSize: 13, color: t0.hintColor, fontWeight: FontWeight.w400))),
    const SizedBox(height: 36),
  ]);

  Widget stagger(double start, Widget child, {double rise = 18, bool scaleIn = false}) =>
      _enter(p: _seg(t, start, 0.18), child: child, rise: rise, scaleIn: scaleIn);

  final form = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    stagger(concept == 0 ? 0.22 : 0.16, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _label(context, T('phone_or_email_label')),
      _field(context, T('enter_your_details')),
      const SizedBox(height: 16),
      _label(context, T('password')),
      _field(context, '••••••••', pw: true),
      const SizedBox(height: 22),
    ])),
    stagger(concept == 0 ? 0.42 : 0.16, SizedBox(
      height: 56,
      child: FilledButton(
        onPressed: () {},
        child: Text(T('login_word'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
    ), scaleIn: true, rise: 12),
    const SizedBox(height: 14),
    stagger(concept == 0 ? 0.56 : 0.16, Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
      TextButton(onPressed: () {}, child: Text(T('have_invite_code'), style: TextStyle(fontSize: 12.5, color: kSlate, fontWeight: FontWeight.w700))),
      Text('·', style: TextStyle(color: t0.hintColor)),
      TextButton(onPressed: () {}, child: Text(T('forgot_pw_q'), style: TextStyle(fontSize: 12.5, color: kSlate, fontWeight: FontWeight.w700))),
    ]), rise: 10),
  ]);

  final lang = _enter(
    p: _seg(t, 0.0, 0.14),
    rise: 8,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(onPressed: () {}, child: const Text('English', style: TextStyle(fontSize: 12.5))),
    ),
  );

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [lang, header, form]);
}

Widget _screen(int concept, double t) {
  final fade = 1 - _seg(t, 0.90, 0.10);
  final pulse = concept == 1 ? math.sin(_seg(t, 0.04, 0.42) * math.pi) : 0.0;
  return Opacity(
    opacity: fade,
    child: AppBackground(
      child: Stack(children: [
        if (pulse > 0)
          Positioned(
            top: 40, left: 0, right: 0,
            child: Center(
              child: Container(
                width: 260, height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [kSlate.withValues(alpha: 0.30 * pulse), kSlate.withValues(alpha: 0)]),
                ),
              ),
            ),
          ),
        SafeArea(
          child: Material(
            color: Colors.transparent,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
              child: Builder(builder: (c) => _body(c, concept, t)),
            ),
          ),
        ),
      ]),
    ),
  );
}

Future<void> _capture(WidgetTester tester, int concept, String dir) async {
  Directory(dir).createSync(recursive: true);
  const frames = 100, stepMs = 50; // 5 ثواني على 20 إطار
  for (var i = 0; i < frames; i++) {
    final t = i / frames;
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: harnessTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: Directionality(textDirection: TextDirection.rtl, child: _screen(concept, t)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: stepMs));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/f${i.toString().padLeft(3, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }
}

void main() {
  testWidgets('حركة شاشة الدخول — مفهوم ١', (tester) async {
    await loadPreviewFonts();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await _capture(tester, 0, '/tmp/login_a');
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('حركة شاشة الدخول — مفهوم ٢', (tester) async {
    await loadPreviewFonts();
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await _capture(tester, 1, '/tmp/login_b');
  }, timeout: const Timeout(Duration(minutes: 6)));
}
