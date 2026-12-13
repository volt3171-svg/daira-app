import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'api.dart';
import 'push.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'screens/ai.dart';
import 'screens/people.dart';
import 'screens/ai_persona.dart';
import 'screens/study.dart';
import 'screens/invite.dart';
import 'screens/profile.dart';
import 'screens/notifications.dart';
import 'screens/places.dart';
import 'screens/my_places.dart';
import 'screens/welcome.dart';
import 'screens/join_group.dart';
import 'screens/settings_v2.dart';
import 'package:app_links/app_links.dart';
import 'widgets.dart';
import 'strings.dart';
import 'third_party_notices.dart';
import 'bubble.dart';
import 'room_session.dart';
import 'screens/voice_live.dart';

/// Screenshot builds only: opens one screen directly. Off in normal builds.
const bool kOpenAi = bool.fromEnvironment('OPEN_AI');
const int kOpenAiConv = int.fromEnvironment('OPEN_AI_CONV');
const bool kOpenPeople = bool.fromEnvironment('OPEN_PEOPLE');
const bool kOpenPersona = bool.fromEnvironment('OPEN_PERSONA');
const bool kOpenStudy = bool.fromEnvironment('OPEN_STUDY');
const bool kOpenInvite = bool.fromEnvironment('OPEN_INVITE');
const bool kOpenProfile = bool.fromEnvironment('OPEN_PROFILE');
const bool kOpenNotif = bool.fromEnvironment('OPEN_NOTIF');
const bool kOpenPlaces = bool.fromEnvironment('OPEN_PLACES');
const bool kOpenMyPlaces = bool.fromEnvironment('OPEN_MYPLACES');

/// A dayra://join?code=XXXX link that arrived before the user finished signing in.
final ValueNotifier<String?> pendingJoinCode = ValueNotifier<String?>(null);
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // تراخيص الطرف التالت (UI Moments، MIT) بتظهر في صفحة التراخيص.
  LicenseRegistry.addLicense(() async* { yield const LicenseEntryWithLineBreaks(['UI Moments'], kUiMomentsLicense); });
  // الأيقونة العايمة: تدوس عليها تفتح الغرفة اللي إنت فيها.
  RoomBubble.init();
  RoomBubble.onOpenRoom = (room, title) {
    if (room <= 0 || RoomSession.screenOpen) return;
    navKey.currentState?.push(MaterialPageRoute(
      builder: (_) => VoiceLiveScreen(roomId: room, title: title)));
  };
  final st = AppState();
  // Push registration never blocks the first frame.
  // أول ما الحساب يجهز: مكافأة أول فتحة في اليوم، وتثبيت الإحالة لو الحساب جاي بكود عضو.
  Future<void> startupRewards() async {
    try {
      final a = await st.api.storeAward('open');
      final got = (a['awarded'] as num?)?.toInt() ?? 0;
      if (got > 0) {
        final ctx = navKey.currentState?.context;
        if (ctx != null && ctx.mounted) toast(ctx, T('open_bonus_toast').replaceAll('{n}', '$got'), kind: ToastKind.done);
      }
    } catch (_) {}
    try { await st.api.referralSettle(); } catch (_) {}
  }
  st.init().then((_) async {
    await initPush(st.api).catchError((_) {});
    await startupRewards();
  }).catchError((_) {});
  // رابط تأكيد تغيير الإيميل: بيكمّل الجلسة وبيرجّع المستخدم للإعدادات.
  Future<void> handleConfirm(Uri uri) async {
    final token = (uri.queryParameters['t'] ?? '').trim();
    if (token.isEmpty) return;
    try {
      final res = await st.api.confirmEmailChange(token);
      if (res == 'ok') {
        try { await st.api.sb.auth.refreshSession(); } catch (_) {}
        try { final me = await st.api.me(); st.setMe(me); } catch (_) {}
      }
      final ctx = navKey.currentState?.context;
      if (ctx != null) {
        final msg = switch (res) {
          'ok' => 'تم تغيير الإيميل',
          'expired' => 'رابط التأكيد انتهت صلاحيته. اطلب تغيير الإيميل تاني.',
          'already_used' => 'الرابط ده اتستخدم قبل كده. اطلب واحد جديد.',
          'update_failed' => 'التغيير ماحصلش. جرّب تاني أو كلّم الدعم.',
          'invalid' => 'الرابط مش صحيح.',
          _ => 'ماحصلش تغيير. جرّب تاني.',
        };
        toast(ctx, msg, kind: res == 'ok' ? ToastKind.done : ToastKind.error);
      }
      navKey.currentState?.push(MaterialPageRoute(builder: (_) => SettingsV2()));
    } catch (_) {}
  }

  void handleLink(Uri? uri) {
    if (uri == null) return;
    if (uri.host == 'confirm' && (uri.scheme == 'com.daira.app' || uri.scheme == 'dayra')) {
      handleConfirm(uri);
      return;
    }
    if (uri.scheme != 'dayra' || uri.host != 'join') return;
    final code = (uri.queryParameters['code'] ?? '').trim().toUpperCase();
    if (code.isNotEmpty) pendingJoinCode.value = code;
  }

  final links = AppLinks();
  links.getInitialLink().then(handleLink).catchError((_) {});
  links.uriLinkStream.listen(handleLink, onError: (_) {});
  pendingJoinCode.addListener(() {
    final code = pendingJoinCode.value;
    final nav = navKey.currentState;
    if (code == null || !st.loggedIn || nav == null) return;
    pendingJoinCode.value = null;
    nav.push(MaterialPageRoute(builder: (_) => JoinGroupScreen(code: code)));
  });

  runApp(ChangeNotifierProvider<AppState>.value(value: st, child: const LammetnaApp()));
}

class LammetnaApp extends StatelessWidget {
  const LammetnaApp({super.key});

  Widget _debugScreen() => kOpenAi
      ? AiScreen(conversationId: kOpenAiConv > 0 ? kOpenAiConv : null)
      : kOpenPeople
          ? const PeopleScreen()
          : kOpenPersona
              ? AiPersonaScreen()
              : kOpenStudy
                  ? StudyTimerScreen()
                  : kOpenInvite
                      ? InviteScreen()
                      : kOpenProfile
                          ? ProfileTab()
                          : kOpenNotif
                              ? NotificationsScreen()
                              : kOpenPlaces
                                  ? PlacesScreen()
                                  : kOpenMyPlaces
                                      ? MyPlacesScreen()
                                      : const HomeScreen();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navKey,
      title: s.t('app'),
      locale: Locale(s.lang == 'en' ? 'en' : 'ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      themeMode: s.appearance == 0 ? ThemeMode.light : ThemeMode.dark,
      theme: buildTheme(s.appearance == 0 ? Brightness.light : Brightness.dark, step: s.appearance == 0 ? 0 : 2),
      darkTheme: buildTheme(Brightness.dark, step: 2),
      builder: (context, child) => WindowSafe(child: child ?? const SizedBox.shrink()),
      home: !s.ready
          ? const LoadingScreen()
          : !s.loggedIn
              ? const AuthScreen()
              : s.needsWelcome
                  ? const WelcomeScreen()
                  : _debugScreen(),
    );
  }
}
