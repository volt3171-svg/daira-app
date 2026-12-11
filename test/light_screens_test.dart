import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/profile.dart';
import 'package:app/screens/chats_list.dart';
import 'package:app/screens/notifications.dart';
import 'package:app/screens/study_tab.dart';
import 'package:app/screens/football.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:app/screens/voice_live.dart';
import 'package:app/screens/my_places.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> homeSummary() async => {
        'study_today': 95,
        'now': {'studying': 12, 'playing': 4, 'people': const []},
      };
  @override
  Future<List<Map<String, dynamic>>> myChallenges() async => const [];
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
  @override
  Future<int> notifUnread() async => 3;
  @override
  Future<List<Map<String, dynamic>>> myNotifications() async => [
        {'id': 1, 'kind': 'like', 'title': 'عجب أحمد بمشاركتك', 'body': 'في غرفة مذاكرة رياضة ٢', 'created_at': DateTime.now().toIso8601String(), 'read': false},
        {'id': 2, 'kind': 'join', 'title': 'مصطفى انضم لمجموعتك', 'body': 'دوري الكورة · الجولة الثالثة', 'created_at': DateTime.now().toIso8601String(), 'read': true},
      ];
  @override
  Future<Map<String, dynamic>> studyStats() async => {
        'today_minutes': 95,
        'week_minutes': 420,
        'streak_days': 5,
      };
  @override
  Future<List<Map<String, dynamic>>> spots({String q = '', String? area, bool? wifi, bool? power, String? noise, bool? free}) async => const [];
  @override
  Future<Map<String, dynamic>> studyRankWeek() async => {'rows': const [], 'me': null};
  @override
  Future<List<Map<String, dynamic>>> pitches({String q = '', String? city, String? type, int? maxPrice, String? date}) async => const [];
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': '', 'email': 'abdo@example.com'};
    ready = true;
    convs = [
      {'id': 1, 'type': 'dm', 'name': 'أحمد مصطفى', 'unread': 2, 'last_msg': 'تمام نتقابل ٧', 'last_at': DateTime.now().toIso8601String(), 'other_id': 'u1'},
      {'id': 2, 'type': 'group', 'name': 'غرفة مذاكرة رياضة ٢', 'unread': 0, 'last_msg': 'مصطفى: هنبدأ الساعة ٨', 'last_at': DateTime.now().toIso8601String()},
      {'id': 3, 'type': 'group', 'name': 'دوري الكورة · الجولة الثالثة', 'unread': 5, 'last_msg': 'محمد: الملعب اتأكد', 'last_at': DateTime.now().toIso8601String()},
    ];
  }
  @override
  Api get api => _fake;
}

void main() {
  final screens = <String, Widget>{
    'profile': const ProfileTab(),
    'chats': const ChatsTab2(),
    'notifications': const NotificationsScreen(),
    'study': const StudyTab(),
    'football': const FootballTab(),
    'settings': SettingsV2(),
    'places': const MyPlacesScreen(),
    'appearance': AppearanceScreen(),
  };

  for (final e in screens.entries) {
    testWidgets('رندر ${e.key}', (tester) async {
      await loadPreviewFonts();
      gGlass.value = true;
      tester.view.physicalSize = const Size(392, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: _PreviewState(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(brightness: Brightness.light),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: AppBackground(child: e.value),
          ),
        ),
      ));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.runAsync(() async {
        final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/light_${e.key}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
