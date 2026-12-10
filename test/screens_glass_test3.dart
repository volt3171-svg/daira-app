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

final _now = DateTime.now();
final _iso = _now.toIso8601String();
final _later = _now.add(const Duration(days: 3)).toIso8601String();
final _weekAgo = _now.subtract(const Duration(days: 5)).toIso8601String();

class _FakeApi extends Api {
  @override
  Future<dynamic> rpc(String fn, [Map<String, dynamic>? p]) async {
    switch (fn) {
      case 'group_info':
        return {
          'id': 1,
          'name': 'غرفة مذاكرة رياضة ٢',
          'member_count': 14,
          'my_role': 'admin',
          'is_public': true,
          'invite_code': 'DAIRA7',
          'description': 'غرفة للمذاكرة الجماعية كل يوم من ٨ لـ١٠ بالليل، بنقسم فيها مجموعات صغيرة.',
          'media': const [],
          'media_count': 6,
          'member_list': const [
            {'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'},
            {'id': 'u2', 'name': 'مصطفى سيد', 'role': 'member'},
            {'id': 'u3', 'name': 'محمود عبد الرحمن', 'role': 'member'},
          ],
        };
      case 'my_mentor_requests':
      case 'my_need_requests':
        return const [];
      case 'my_notifications':
        return const [];
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> events({String type = '', String area = '', String q = '', bool includePast = false}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> myEvents() async => const [];
  @override
  Future<Map<String, dynamic>> eventDetail(int id) async => {
        'id': id,
        'title': 'دوري الكورة · الجولة الثالثة',
        'type': 'tournament',
        'starts_at': _later,
        'area': 'المحلة الكبرى',
        'city': 'الغربية',
        'fee': 30,
        'taken': 12,
        'max_participants': 16,
        'waitlisted': 0,
        'status': 'open',
        'my_status': 'registered',
        'registration_open': true,
        'reg_deadline': _later,
        'description': 'دوري بين فرق المدارس، الجولة التالتة يوم الخميس على ملعب النصر. الماتش ساعة ونص والتحكيم من اتحاد المنطقة.',
        'participants': const [
          {'id': 'u1', 'name': 'أحمد مصطفى', 'status': 'registered'},
          {'id': 'u2', 'name': 'مصطفى سيد', 'status': 'registered'},
          {'id': 'u3', 'name': 'محمود عبد الرحمن', 'status': 'registered'},
          {'id': 'u4', 'name': 'كريم فتحي', 'status': 'registered'},
        ],
      };
  @override
  Future<dynamic> eventBracket(int id) async => {
        'rounds': const [
          {'name': 'نص النهائي', 'matches': const [
            {'a': 'فريق النصر', 'b': 'فريق الأمل', 'score_a': 2, 'score_b': 1},
            {'a': 'فريق الشبان', 'b': 'فريق المحلة', 'score_a': 0, 'score_b': 3},
          ]},
        ],
      };
  @override
  Future<List<Map<String, dynamic>>> eventChatList(int id) async => [
        {'id': 1, 'body': 'الملعب اتأكد للجولة التالتة يوم الخميس', 'name': 'أحمد مصطفى', 'mine': false, 'created_at': _iso},
        {'id': 2, 'body': 'تمام، هنقسم الفرق قبل الماتش بنص ساعة', 'name': 'مصطفى سيد', 'mine': false, 'created_at': _iso},
        {'id': 3, 'body': 'أنا جاي بدري ومعايا الكورة', 'name': 'عبدالرحمن', 'mine': true, 'created_at': _iso},
      ];
  @override
  Future<List<Map<String, dynamic>>> spots({String q = '', String? area, bool? wifi, bool? power, String? noise, bool? free}) async => const [];
  @override
  Future<Map<String, dynamic>> spotDetail(int id) async => {
        'id': id,
        'name': 'قهوة وسط البلد',
        'area': 'المحلة الكبرى',
        'city': 'الغربية',
        'price_range': 'cheap',
        'avg_stars': 4.6,
        'ratings_count': 18,
        'address': 'شارع البحر، المحلة الكبرى',
        'hours': '١٠ الصبح – ١٢ بالليل',
        'map_url': 'https://maps.google.com/?q=30.97,31.16',
        'wifi': true,
        'power': true,
        'noise': 'quiet',
        'offer': 'خصم ٢٠٪ للطلبة',
        'my_fav': false,
        'description': 'مكان هادي للمذاكرة، فيه واي فاي وكهربا في كل ترابيزة، والقهوة بـ١٥ جنيه.',
        'ratings': const [
          {'id': 1, 'name': 'أحمد مصطفى', 'stars': 5, 'comment': 'هادي جداً والمذاكرة فيه مريحة.'},
          {'id': 2, 'name': 'مصطفى سيد', 'stars': 4, 'comment': 'الواي فاي سريع، بس الزحمة بعد العصر.'},
        ],
      };
  @override
  Future<List<Map<String, dynamic>>> studyRooms() async => const [];
  @override
  Future<Map<String, dynamic>> challengeDetail(int id) async => {
        'id': id,
        'title': 'تحدي مذاكرة الأسبوع',
        'target_minutes': 600,
        'my_minutes': 240,
        'members': 8,
        'open': true,
        'my_joined': true,
        'my_done': false,
        'starts_at': _weekAgo,
        'ends_at': _later,
        'description': 'ذاكر ١٠ ساعات في الأسبوع، والوقت بيتحسب من جلسات المذاكرة في التطبيق.',
        'leaderboard': const [
          {'name': 'أحمد مصطفى', 'minutes': 540, 'done': true},
          {'name': 'محمود عبد الرحمن', 'minutes': 420, 'done': false},
          {'name': 'كريم فتحي', 'minutes': 300, 'done': false},
        ],
      };
  @override
  Future<List<Map<String, dynamic>>> challenges() async => const [];
  @override
  Future<Map<String, dynamic>> mentorDetail(int id) async => {
        'id': id,
        'name': 'أستاذ محمود عبد الحميد',
        'headline': 'مدرس رياضيات · ثانوية عامة',
        'expertise': const ['رياضيات', 'فيزياء', 'مراجعة ليلة الامتحان'],
        'grade': 'ثانوية عامة',
        'area': 'المحلة الكبرى',
        'city': 'الغربية',
        'bio': 'مدرس رياضيات بخبرة ١٢ سنة في الثانوية العامة، وبشرح مراجعات على شكل جلسات قصيرة.',
        'my_request': null,
        'mine': false,
      };
  @override
  Future<List<Map<String, dynamic>>> mentors({String q = ''}) async => const [];
  @override
  Future<dynamic> myMentorRequests() async => const [];
  @override
  Future<Map<String, dynamic>> groupInfo(int cid) async => {
        'id': cid,
        'name': 'غرفة مذاكرة رياضة ٢',
        'member_count': 14,
        'my_role': 'admin',
        'is_public': true,
        'invite_code': 'DAIRA7',
        'description': 'غرفة للمذاكرة الجماعية كل يوم من ٨ لـ١٠ بالليل، بنقسم فيها مجموعات صغيرة.',
        'media': const [],
        'media_count': 6,
        'member_list': const [
          {'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'},
          {'id': 'u2', 'name': 'مصطفى سيد', 'role': 'member'},
          {'id': 'u3', 'name': 'محمود عبد الرحمن', 'role': 'member'},
        ],
      };
  @override
  Future<List<Map<String, dynamic>>> convMembers(int cid) async => const [
        {'id': 'u1', 'name': 'أحمد مصطفى', 'role': 'admin'},
        {'id': 'u2', 'name': 'مصطفى سيد', 'role': 'member'},
      ];
  @override
  Future<List<Map<String, dynamic>>> messages(int convId, {int? before, int limit = 40}) async => [
        {'id': 1, 'text': 'الغرفة هتبدأ ٨ بالليل، اللي جاي يقول', 'sender_id': 'u1', 'sender_name': 'أحمد مصطفى', 'created_at': _iso},
        {'id': 2, 'text': 'أنا جاي، هجيب معايا مسائل التفاضل', 'sender_id': 'u2', 'sender_name': 'مصطفى سيد', 'created_at': _iso},
        {'id': 3, 'text': 'تمام نتقابل ٨ وأنا فاتح الغرفة', 'sender_id': 'preview', 'sender_name': 'عبدالرحمن', 'created_at': _iso},
      ];
  @override
  Future<Map<String, dynamic>> bookingCard(int id) async => {
        'id': id,
        'pitch': 'ملعب النصر',
        'play_date': _later,
        'starts_at': _later,
        'minutes': 60,
        'players': 10,
        'total': 300,
        'per_player': 30,
        'deposit': 100,
        'pay_number': '01012345678',
        'pay_method': 'فودافون كاش',
        'cancel_deadline': _later,
        'phone': '01012345678',
        'link': '',
      };
  @override
  Future<Map<String, dynamic>> needDetail(int id) async => {
        'id': id,
        'mine': false,
        'status': 'open',
        'creator_name': 'محمود عبد الرحمن',
        'area': 'المحلة الكبرى',
        'pitch_name': 'ملعب النصر',
        'starts_at': _iso,
        'start_time': _iso,
        'minutes': 60,
        'positions': const ['mid', 'att'],
        'skill': 'any',
        'visibility': 'public',
        'note': 'ناقصنا اتنين، الماتش ٩ بالليل والملعب محجوز.',
        'taken': 8,
        'spots': 10,
        'my_request': null,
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
      {'id': 1, 'type': 'group', 'name': 'غرفة مذاكرة رياضة ٢', 'unread': 0, 'members': 14, 'last_msg': 'مصطفى: هنبدأ الساعة ٨', 'last_at': _iso},
    ];
  }
  @override
  Api get api => _fake;
}

void main() {
  final conv = {'id': 1, 'type': 'group', 'name': 'غرفة مذاكرة رياضة ٢', 'unread': 0, 'members': 14};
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
