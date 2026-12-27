import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/home.dart';
import 'package:app/screens/news.dart';
import 'package:app/screens/groups.dart';
import '_harness.dart';

Map<String, dynamic> _place(String n, String city) => {
      'id': n.hashCode, 'name': n, 'type': 'cafe', 'city': city, 'area': city,
      'rating': 4.6, 'wifi': true, 'power': true, 'free': false, 'price': 45,
      'photo': null, 'open': true,
    };

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary({bool force = false}) async => {
        'study_today': 0,
        'now': {'studying': 0, 'playing': 0, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => const [];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
  @override
  Future<int> notifUnread() async => 0;
  @override
  Future<List<Map<String, dynamic>>> estTypes() async => const [
        {'key': 'cafe', 'label': 'كافيه'},
        {'key': 'restaurant', 'label': 'مطعم'},
      ];
  @override
  Future<List<Map<String, dynamic>>> places(String? type) async => [
        _place('كافيه سمارت', 'طنطا'),
        _place('قهوة وبس', 'المحلة'),
        _place('كافيه النخيل', 'طنطا'),
        _place('كافيه الصفوة', 'المنصورة'),
        _place('كافيه الشروق', 'طنطا'),
        _place('كافيه الميدان', 'طنطا'),
      ];
  @override
  Future<List<Map<String, dynamic>>> posts() async => [
        for (var i = 1; i <= 5; i++)
          {'id': i, 'title': 'خبر رقم $i', 'body': 'تفاصيل الخبر رقم $i في دايرة.', 'created_at': DateTime.now().toIso8601String()},
      ];
  @override
  Future<List<Map<String, dynamic>>> listGroups({String q = '', String? kind}) async => [
        for (var i = 1; i <= 5; i++)
          {'id': i, 'name': 'جروب رقم $i', 'member_count': 10 + i, 'kind': 'interest', 'joined': false, 'photo': null},
      ];
  @override
  Future<List<Map<String, dynamic>>> myNotifications() async => const [];
  @override
  Future<List<Map<String, dynamic>>> myFriends() async => const [];
  @override
  Future<List<Map<String, dynamic>>> friendRequests() async => const [];
  @override
  Future<List<Map<String, dynamic>>> challenges() async => const [];
  @override
  Future<List<Map<String, dynamic>>> studyRooms() async => const [];
  @override
  Future<List<Map<String, dynamic>>> spots({String q = '', String? area, bool? wifi, bool? power, String? noise, bool? free}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> pitches({String q = '', String? city, String? type, int? maxPrice, String? date}) async => const [];
  @override
  Future<Map<String, dynamic>> studyStats() async => {'today_minutes': 0, 'week_minutes': 0, 'streak_days': 0};
  @override
  Future<Map<String, dynamic>> studyRankWeek() async => {'rows': const [], 'me': null};
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': '', 'email': 'abdo@example.com'};
    ready = true;
    convs = [
      {'id': 1, 'type': 'dm', 'name': 'أحمد مصطفى', 'unread': 2, 'last_msg': 'تمام نتقابل ٧', 'last_at': DateTime.now().toIso8601String(), 'other_id': 'u1'},
    ];
  }
  @override
  Api get api => _fake;
}

Widget _app(AppState st, Widget home) => RepaintBoundary(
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
          home: home,
        ),
      ),
    );

Future<void> _shot(WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('تابات 360', (tester) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final st = _PreviewState()..prefs = prefs;
    gGlass.value = true;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(st, const HomeScreen()));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shot(tester, '/downloads/tab_home.png');

    for (final e in {'منشآت': 'places', 'حسابي': 'profile', 'شات': 'chats', 'مذاكرة': 'study'}.entries) {
      final f = find.text(e.key).last;
      await tester.tap(f, warnIfMissed: false);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _shot(tester, '/downloads/tab_${e.value}_bottom.png');
    }
  });

  for (final e in <String, Widget>{'news': const NewsTab(), 'groups': const GroupsTab()}.entries) {
    testWidgets('شاشة ${e.key}', (tester) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final st = _PreviewState()..prefs = prefs;
      gGlass.value = true;
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(st, AppBackground(child: e.value)));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _shot(tester, '/downloads/tab_${e.key}_bottom.png');
    });
  }
}
