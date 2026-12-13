// الشاشة الحقيقية بعد الربط: UserProfileScreen بترسم FriendProfileView.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/screens/profile.dart';
import 'package:app/glass_theme.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> userCard(String id) async {
    final base = <String, dynamic>{
      'id': id,
      'name': 'مريم أشرف',
      'username': 'mariam',
      'bio': 'بذاكر طب، وبحب الكيمياء والرسم.',
      'city': 'المحلة الكبرى',
      'school': 'ثانوية المحلة',
      'photo': null,
      'blocked': false,
    };
    // غير الصديق: السيرفر بيرجّع النقط والخطة وتاريخ العضوية فاضيين.
    if (id == 'stranger') {
      return {...base, 'friend_state': 'none', 'points': null, 'plan': null, 'created_at': null};
    }
    return {...base, 'friend_state': 'friends', 'points': 1240, 'plan': 'plus', 'created_at': '2026-03-11T10:00:00Z'};
  }
}

class _P extends AppState {
  final _f = _FakeApi();
  _P() {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'role': 'user'};
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _render(WidgetTester tester, String userId, String path) async {
  await loadPreviewFonts();
  gGlass.value = true;
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: ChangeNotifierProvider<AppState>.value(
      value: _P(),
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
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: GlassBackground(child: UserProfileScreen(userId: userId)),
        ),
      ),
    ),
  ));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    img.dispose();
  });
}

void main() {
  testWidgets('بروفايل صديق', (tester) async {
    await _render(tester, 'u1', '/tmp/fp-friend.png');
    expect(find.text('مريم أشرف'), findsOneWidget);
    expect(find.textContaining('mariam'), findsOneWidget);
    expect(find.text('راسله'), findsOneWidget);
    expect(find.text('النقط'), findsOneWidget);
  });

  testWidgets('بروفايل غريب', (tester) async {
    await _render(tester, 'stranger', '/tmp/fp-stranger.png');
    expect(find.text('مريم أشرف'), findsOneWidget);
    expect(find.text('المحلة الكبرى'), findsOneWidget);
    // مفيش نقط ولا خطة ولا تاريخ عضوية لغير الصديق
    expect(find.text('النقط'), findsNothing);
    expect(find.text('عضو من'), findsNothing);
    expect(find.text('بلس'), findsNothing);
  });
}
