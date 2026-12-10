import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:app/screens/events.dart';
import 'package:app/screens/news.dart';
import 'package:app/screens/groups.dart';
import 'package:app/screens/spots.dart';
import 'package:app/screens/study_rooms.dart';
import 'package:app/screens/challenges.dart';
import 'package:app/screens/need.dart';
import 'package:app/screens/people.dart';
import 'package:app/screens/invite.dart';
import 'package:app/screens/plus.dart';
import 'package:app/screens/create_group.dart';
import 'package:app/screens/mentors.dart';
import 'package:app/screens/ai.dart';
import 'package:app/screens/ai_persona.dart';
import 'package:app/screens/welcome.dart';
import 'package:app/screens/auth.dart';
import 'package:app/screens/join_group.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<List<Map<String, dynamic>>> studyRooms() async => const [];
  @override
  Future<List<Map<String, dynamic>>> spots({String q = '', String? area, bool? wifi, bool? power, String? noise, bool? free}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> myFavoriteSpots() async => const [];
  @override
  Future<List<Map<String, dynamic>>> events({String type = '', String area = '', String q = '', bool includePast = false}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> myEvents() async => const [];
  @override
  Future<Map<String, dynamic>> myInvite() async => {'code': 'DAIRA7', 'invited': 3, 'points': 30};
  @override
  Future<Map<String, dynamic>> myPlus() async => {'active': false, 'plan': null, 'since': null};
  @override
  Future<List<Map<String, dynamic>>> mentors({String q = ''}) async => const [];
  @override
  Future<dynamic> myMentorRequests() async => const [];
  @override
  Future<List<Map<String, dynamic>>> searchPeople(String q) async => const [];
  @override
  Future<List<Map<String, dynamic>>> myFriends() async => const [];
  @override
  Future<List<Map<String, dynamic>>> friendRequests() async => const [];
  @override
  Future<List<Map<String, dynamic>>> needPosts({String? area, String? date, String q = '', bool onlyFree = true}) async => const [];
  @override
  Future<List<Map<String, dynamic>>> challenges() async => const [];
  @override
  Future<Map<String, dynamic>> aiStatus() async => {'available': true, 'remaining': 10, 'limit': 10};
  @override
  Future<List<Map<String, dynamic>>> aiConversations() async => const [];
  @override
  Future<Map<String, dynamic>> myPersona() async => {'persona': 'friend', 'name': 'دايرة'};
  @override
  Future<List<Map<String, dynamic>>> personaList() async => const [];
  @override
  Future<List<Map<String, dynamic>>> posts() async => const [];
  @override
  Future<List<Map<String, dynamic>>> listGroups({String q = '', String? kind}) async => const [];
  @override
  Future<dynamic> groupByCode(String code) async => null;
  @override
  Future<int> notifUnread() async => 0;
}

class _PreviewState extends AppState {
  final _fake = _FakeApi();
  _PreviewState() {
    me = {'id': 'preview', 'name': 'عبدالرحمن', 'username': 'abdo', 'points': 240, 'city': 'المحلة', 'school': 'ثانوية المحلة', 'bio': '', 'email': 'abdo@example.com'};
    ready = true;
  }
  @override
  Api get api => _fake;
}

void main() {
  final screens = <String, Widget>{
    'events': const EventsTab(),
    'news': const NewsTab(),
    'groups': const GroupsTab(),
    'spots': const StudySpotsScreen(),
    'rooms': const StudyRoomsScreen(),
    'challenges': const ChallengesScreen(),
    'need': const NeedListScreen(),
    'people': const PeopleScreen(),
    'invite': const InviteScreen(),
    'plus': const PlusScreen(),
    'create_group': const CreateGroupScreen(),
    'mentors': const MentorsScreen(),
    'ai': const AiScreen(),
    'ai_persona': const AiPersonaScreen(),
    'welcome': const WelcomeScreen(),
    'auth': const AuthScreen(),
    'join_group': const JoinGroupScreen(),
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
        File('/downloads/g2_${e.key}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
