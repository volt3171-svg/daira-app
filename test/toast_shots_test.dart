import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/api.dart';
import 'package:app/screens/ai.dart';
import 'package:app/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '_harness.dart';

Future<void> shot(WidgetTester tester, String name) async {
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('toast on the library screen', (tester) async {
    await loadPreviewFonts();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final rows = <Map<String, dynamic>>[
      {'id': 1, 'title': 'شرح درس الحركة في العلوم', 'updated_at': '2026-12-08T20:10:00'},
      {'id': 2, 'title': 'مسألة رياضيات: تمرين 6 صفحة 42', 'updated_at': '2026-12-07T18:02:00'},
      {'id': 3, 'title': 'أسئلة مراجعة اللغة العربية', 'updated_at': '2026-12-06T09:45:00'},
    ];

    Widget app(Widget child) => RepaintBoundary(
          key: const ValueKey('shot'),
          child: ChangeNotifierProvider<AppState>.value(
            value: AppState(),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: harnessTheme(),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
              home: child,
            ),
          ),
        );

    await tester.pumpWidget(app(AiLibraryScreen(loader: (_) async => rows)));
    await tester.pumpAndSettle();

    // done state: real showToast path, fired over the real screen
    final ctx = tester.element(find.byType(AiLibraryScreen));
    showToast(ctx, 'تم حذف المحادثة', kind: ToastKind.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('تم حذف المحادثة'), findsOneWidget, reason: 'toast text missing');
    expect(find.byType(Overlay), findsWidgets);
    await shot(tester, 'toast_done');

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    // error state
    showToast(tester.element(find.byType(AiLibraryScreen)), 'مش قادر أحذف المحادثة، جرّب تاني',
        kind: ToastKind.error);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await shot(tester, 'toast_error');

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    // long message, to show it wraps to two lines inside the pill
    showToast(tester.element(find.byType(AiLibraryScreen)),
        'مش قادر أوصل للسيرفر دلوقتي، اتأكد من النت وجرّب تاني', kind: ToastKind.error);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await shot(tester, 'toast_long');
  });
}
