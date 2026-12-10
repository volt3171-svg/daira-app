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
import 'package:app/screens/events.dart';
import 'package:app/screens/event_room.dart';
import 'package:app/screens/spots.dart';
import 'package:app/screens/study_rooms.dart';
import 'package:app/screens/challenges.dart';
import 'package:app/screens/mentors.dart';
import 'package:app/screens/group_info_v2.dart';
import 'package:app/screens/booking_done.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/need.dart';
import '_harness.dart';

final _now = DateTime.now().toIso8601String();

class _FakeApi extends Api {
  @override
  Future<List<Map<String, dynamic>>> events({String type = '', String area = '', String q = '', bool includePast = false}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> myEvents() async => const [];
  @override
  Future<Map<String, dynamic>> eventDetail(int id) async => {
        'id': id,
        'title': 'دوري الكورة · الجولة الثالثة',
        'kind': 'tournament',
        'place': 'ملعب النصر',
        'area': 'المحلة',
        'starts_at': _now,
        'players': 12,
        'max_players': 16,
        'fee': 30,
        'registered': true,
        'description': 'دوري بين فرق المدارس، الجولة التالتة يوم الخميس.',
      };
  @override
  Future<dynamic> eventBracket(int id) async => {'rounds': const []};
  @override
  Future<List<Map<String, dynamic>>> eventChatList(int id) async => const [];
  @override
  Future<List<Map<String, dynamic>>> spots({String q = '', String? area, bool? wifi, bool? power, String? noise, bool? free}) async => const [];
  @override
  Future<Map<String, dynamic>> spotDetail(int id) async => {
        'id': id,
        'name': 'قهوة وسط البلد',
        'area': 'المحلة',
        'wifi': true,
        'power': true,
        'noise': 'هادي',
        'free': true,
        'avg_stars': 4.5,
        'ratings': const [],
        'my_fav': false,
        'description': 'مكان هادي للمذاكرة، فيه واي فاي وكهربا.',
      };
  @override
  Future<List<Map<String, dynamic>>> studyRooms() async => const [];
  @override
  Future<Map<String, dynamic>> challengeDetail(int id) async => {
        'id': id,
        'title': 'تحدي مذاكرة الأسبوع',
        'target_minutes': 600,
        'done_minutes': 240,
        'days': 7,
        'members': 8,
        'joined': true,
        'ends_at': _now,
        'description': 'ذاكر ١٠ ساعات في الأسبوع.',
      };
  @override
  Future<List<Map<String, dynamic>>> challenges() async => const [];
  @override
  Future<Map<String, dynamic>> mentorDetail(int id) async => {
        'id': id,
        'name': 'أستاذ محمود عبد الحميد',
        'subject': 'رياضة',
        'bio': 'مدرس رياضة بخبرة ١٢ سنة.',
        'rating': 4.8,
        'sessions': 40,
        'free': true,
        'city': 'المحلة',
      };
  @override
  Future<List<Map<String, dynamic>>> mentors({String q = ''}) async => const [];
  @override
  Future<dynamic> myMentorRequests() async => const [];
  @override
  Future<Map<String, dynamic>> groupInfo(int cid) async => {
        'id': cid,
        'name': 'غرفة مذاكرة رياضة ٢',
        'members': const [
          {'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'},
          {'id': 'u2', 'name': 'مصطفى سيد', 'role': 'member'},
        ],
        'code': 'GRP123',
        'description': 'غرفة للمذاكرة الجماعية.',
        'kind': 'study',
      };
  @override
  Future<List<Map<String, dynamic>>> convMembers(int cid) async => const [
        {'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'},
        {'id': 'u2', 'name': 'مصطفى سيد', 'role': 'member'},
      ];
  @override
  Future<List<Map<String, dynamic>>> messages(int convId, {int? before, int limit = 40}) async => [
        {'id': 1, 'body': 'تمام نتقابل الساعة ٨', 'mine': false, 'sender_name': 'أحمد مصطفى', 'created_at': _now, 'kind': 'text'},
        {'id': 2, 'body': 'ماشي أنا جاي', 'mine': true, 'sender_name': 'عبدالرحمن', 'created_at': _now, 'kind': 'text'},
      ];
  @override
  Future<Map<String, dynamic>> bookingCard(int id) async => {
        'id': id,
        'pitch': 'ملعب النصر',
        'play_date': _now,
        'starts_at': _now,
        'minutes': 60,
        'players': 10,
        'total': 300,
        'per_player': 30,
        'deposit': 100,
        'pay_number': '01000000000',
        'pay_method': 'فودافون كاش',
        'cancel_deadline': _now,
        'phone': '01000000000',
        'link': '',
      };
  @override
  Future<Map<String, dynamic>> needDetail(int id) async => {
        'id': id,
        'title': 'محتاج لاعب في ماتش النهاردة',
        'body': 'ناقصنا واحد في ماتش الساعة ٩.',
        'area': 'المحلة',
        'date': _now,
        'free': true,
        'author': 'أحمد مصطفى',
        'joined': false,
      };
  @override
  Future<List<Map<String, dynamic>>> myNeedRequests() async => const [];
  @override
  Future<int> notifUnread() async => 0;
  @override
  Future<List<Map<String, dynamic>>> myBookings() async => const [];
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': '', 'email': 'abdo@example.com'};
    ready = true;
    convs = [
      {'id': 1, 'type': 'group', 'name': 'غرفة مذاكرة رياضة ٢', 'unread': 0, 'last_msg': 'مصطفى: هنبدأ الساعة ٨', 'last_at': _now},
    ];
  }
  @override
  Api get api => _fake;
}

void main() {
  final conv = {'id': 1, 'type': 'group', 'name': 'غرفة مذاكرة رياضة ٢', 'unread': 0};
  final screens = <String, Widget>{
    'event_detail': const EventScreen(id: 1),
    'event_room': const EventRoomScreen(id: 1, title: 'دوري الكورة · الجولة الثالثة', isTournament: true),
    'spot_detail': const SpotScreen(id: 1),
    'challenge_detail': const ChallengeScreen(id: 1),
    'mentor_detail': const MentorScreen(id: 1),
    'group_info': const GroupInfoV2(convId: 1),
    'chat': ChatScreen(conv: Map<String, dynamic>.from(conv)),
    'need_post': const NeedPostScreen(id: 1),
    'my_events': const MyEventsScreen(),
    'booking_done': const BookingConfirmedScreen(bookingId: 1),
  };

  for (final e in screens.entries) {
    testWidgets('رندر ${e.key}', (tester) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final state = _PreviewState()..prefs = prefs;
      gGlass.value = true;
      tester.view.physicalSize = const Size(392, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: state,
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
        File('/downloads/g3_${e.key}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
