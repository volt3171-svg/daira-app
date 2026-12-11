import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/screens/admin_plus.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<List<Map<String, dynamic>>> adminPlusRequests({String status = 'pending'}) async => [
        {'id': 7, 'name': 'محمود عبد الرحمن', 'username': 'mahmoud', 'plan_kind': 'monthly', 'amount': 49,
         'method': 'vodafone', 'ref': '884213', 'proof_path': 'p.jpg', 'status': 'pending', 'note': null},
        {'id': 8, 'name': 'سلمى حسن', 'username': 'salma', 'plan_kind': 'quarterly', 'amount': 129,
         'method': 'instapay', 'ref': '551907', 'proof_path': '', 'status': 'pending', 'note': null},
      ];
  @override
  Future<List<Map<String, dynamic>>> adminListUsers(String q) async => [
        {'id': 'u1', 'name': 'محمود عبد الرحمن', 'username': 'mahmoud', 'points': 200},
        {'id': 'u2', 'name': 'سلمى حسن', 'username': 'salma', 'points': 40},
      ];
}

class _S extends AppState {
  final _f = _FakeApi();
  _S() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'role': 'super_admin'};
    ready = true;
  }
  @override
  Api get api => _f;
}

void main() {
  testWidgets('إدارة البلص والنقط', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _S()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    ui.Image? pic;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(File('/downloads/image-7056461f.jpg').readAsBytesSync());
      pic = (await codec.getNextFrame()).image;
    });
    SignedImage.debugBuilder = (path, fit) => RawImage(image: pic, fit: fit);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: st,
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
          home: const AdminPlusScreen(),
        ),
      ),
    ));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async => Future.delayed(const Duration(milliseconds: 250)));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/admin_plus_1.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    // التبويب التاني
    await tester.tap(find.text('النقط'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/admin_plus_2.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
