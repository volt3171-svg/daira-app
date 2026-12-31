import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'api.dart';
import 'push.dart';
import 'screens/auth.dart';
import 'screens/push_permission.dart';
import 'screens/signup_suggestions.dart';
import 'screens/home.dart';
import 'screens/ai.dart';
import 'screens/people.dart';
import 'screens/ai_persona.dart';
import 'screens/study.dart';
import 'screens/invite.dart';
import 'screens/profile.dart';
import 'screens/notifications.dart';
import 'screens/welcome.dart';
import 'screens/join_group.dart';
import 'screens/settings_v2.dart';
import 'package:app_links/app_links.dart';
import 'widgets.dart';
import 'strings.dart';
import 'licenses.dart';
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

/// A dayra://join?code=XXXX link that arrived before the user finished signing in.
final ValueNotifier<String?> pendingJoinCode = ValueNotifier<String?>(null);
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // تراخيص الطرف التالت ونص القرآن (مشروع تنزيل) بتظهر في صفحة التراخيص.
  registerAppLicenses();
  // الأيقونة العايمة: تدوس عليها تفتح الغرفة اللي إنت فيها.
  RoomBubble.init();
  RoomBubble.onOpenRoom = (room, title) {
    if (room <= 0 || RoomSession.screenOpen) return;
    navKey.currentState?.push(MaterialPageRoute(
      builder: (_) => VoiceLiveScreen(roomId: room, title: title)));
  };
  final st = AppState();
  final push = PushService(st.api);
  String? pushUser;
  RemoteMessage? pendingPush;
  bool routingPush = false;
  bool checkingPermission = false;
  bool signingOut = false;
  st.beforeLogout = () async {
    signingOut = true;
    pushUser = null;
    pendingPush = null;
    await push.detach();
  };

  bool forActiveAccount(RemoteMessage event) => event.data['recipient'] == pushUser;

  Future<void> processPush() async {
    final nav = navKey.currentState;
    final event = pendingPush;
    final uid = pushUser;
    if (routingPush || event == null || uid == null || nav == null || st.needsWelcome || st.needsSignupSuggestions) return;
    pendingPush = null;
    if (!forActiveAccount(event)) return;
    routingPush = true;
    try {
      final opened = await openNotification(nav, st, event.data, stillActive: () => pushUser == uid);
      if (!opened && pushUser == uid && nav.mounted) {
        nav.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
      }
    } finally {
      routingPush = false;
      if (pendingPush != null) unawaited(processPush());
    }
  }

  push.onOpen = (event) {
    pendingPush = event;
    unawaited(processPush());
  };
  push.onForeground = (event) {
    final nav = navKey.currentState;
    final context = nav?.overlay?.context;
    final note = event.notification;
    if (context == null || note == null || pushUser == null || !forActiveAccount(event)) return;
    showToast(context, [note.title, note.body].whereType<String>().where((v) => v.isNotEmpty).join(': '),
      actionLabel: st.t('push_open'), onAction: () => push.onOpen?.call(event));
  };

  Future<void> maybeAskForPush() async {
    final uid = pushUser;
    final nav = navKey.currentState;
    if (uid == null || nav == null || st.needsWelcome || st.needsSignupSuggestions || checkingPermission ||
        st.me?['notif_enabled'] == false || !PushService.supported) return;
    final key = 'daira_push_prompt_seen_$uid';
    if (st.prefs.getBool(key) == true) return;
    checkingPermission = true;
    try {
      final status = await push.status();
      if (status == null || status == AuthorizationStatus.authorized || pushUser != uid || pendingPush != null || routingPush || st.prefs.getBool(key) == true) return;
      if (!nav.mounted) return;
      await st.prefs.setBool(key, true);
      if (pushUser != uid || !nav.mounted) return;
      final context = nav.overlay?.context;
      if (context != null && await showPushPermission(context, st) == true && pushUser == uid) {
        await push.request();
      }
    } finally {
      checkingPermission = false;
    }
  }

  st.addListener(() {
    if (!st.ready) return;
    if (signingOut && st.loggedIn) return;
    signingOut = false;
    final uid = st.loggedIn && kConfigured ? st.api.uid : null;
    if (uid != pushUser) {
      if (pushUser != null) pendingPush = null;
      pushUser = uid;
      if (uid != null) push.attach(uid);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(processPush());
      unawaited(maybeAskForPush());
    });
  });
  AppLifecycleListener(onResume: push.resume);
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
          'verify_new' => 'بعتنالك لينك تاني على إيميلك الجديد. افتحه عشان نكمّل التغيير.',
          'expired' => 'رابط التأكيد انتهت صلاحيته. اطلب تغيير الإيميل تاني.',
          'already_used' => 'الرابط ده اتستخدم قبل كده. اطلب واحد جديد.',
          'update_failed' => 'التغيير ماحصلش. جرّب تاني أو كلّم الدعم.',
          'invalid' => 'الرابط مش صحيح.',
          _ => 'ماحصلش تغيير. جرّب تاني.',
        };
        toast(ctx, msg, kind: res == 'ok' ? ToastKind.done : ToastKind.error);
      }
      navKey.currentState?.push(MaterialPageRoute(builder: (_) => SettingsV2(push: push)));
    } catch (_) {}
  }

  void handleLink(Uri? uri) {
    if (uri == null) return;
    if (uri.host == 'confirm' && (uri.scheme == 'com.daira.app' || uri.scheme == 'dayra')) {
      // لينك التأكيد https بيرجع على التطبيق بالجلسة في الـfragment.
      if (uri.fragment.contains('access_token')) {
        st.confirmSession(uri).then((ok) {
          final ctx = navKey.currentState?.context;
          if (ctx == null) return;
          toast(ctx, ok ? 'تم تأكيد إيميلك، أهلًا بيك في دايرا' : 'اللينك مش صالح أو انتهى. اطلب لينك جديد.',
              kind: ok ? ToastKind.done : ToastKind.error);
        });
        return;
      }
      // لينك تأكيد الإيميل الجديد: token_hash + type=signup
      final th = (uri.queryParameters['token_hash'] ?? '').trim();
      if (th.isNotEmpty) {
        st.confirmEmail(th).then((ok) {
          final ctx = navKey.currentState?.context;
          if (ctx == null) return;
          toast(ctx, ok ? 'تم تأكيد إيميلك، أهلًا بيك في دايرا' : 'اللينك مش صالح أو انتهى. اطلب لينك جديد.',
              kind: ok ? ToastKind.done : ToastKind.error);
        });
        return;
      }
      handleConfirm(uri);
      return;
    }
    final isAuthReturn = uri.host == 'login-callback' &&
        (uri.queryParameters.containsKey('code') ||
         uri.fragment.contains('access_token') ||
         uri.queryParameters.containsKey('error'));
    if (isAuthReturn) {
      st.finishGoogle(uri).then((err) {
        if (err == null) return;
        // الشاشة بتعرض السبب بنفسها لما يكون ناقص كود أو اسم.
        final s2 = st;
        if (s2.googlePending) return;
        final ctx = navKey.currentState?.context;
        if (ctx != null && ctx.mounted) toast(ctx, st.err(ApiError(err)), kind: ToastKind.error);
      });
      return;
    }
    if (uri.scheme != 'dayra' || uri.host != 'join') return;
    final code = (uri.queryParameters['code'] ?? '').trim().toUpperCase();
    if (code.isNotEmpty) pendingJoinCode.value = code;
  }

  // قناة اللينكات في أندرويد بتشيل سامع واحد بس، وآخر واحد بيسجل هو اللي بياخد اللينك.
  // Supabase بيسجل سامعه جوه التهيئة، فبنسجل إحنا بعدها عشان اللينك يوصل لنا إحنا.
  final links = AppLinks();
  void startLinks() {
    links.getInitialLink().then(handleLink).catchError((_) {});
    links.uriLinkStream.listen(handleLink, onError: (_) {});
  }

  st.init().then((_) async {
    startLinks();
    await startupRewards();
  }).catchError((_) {});

  pendingJoinCode.addListener(() {
    final code = pendingJoinCode.value;
    final nav = navKey.currentState;
    if (code == null || !st.loggedIn || nav == null) return;
    pendingJoinCode.value = null;
    nav.push(MaterialPageRoute(builder: (_) => JoinGroupScreen(code: code)));
  });

  runApp(ChangeNotifierProvider<AppState>.value(value: st, child: LammetnaApp(push: push)));
}

class LammetnaApp extends StatelessWidget {
  const LammetnaApp({super.key, this.push});
  final PushService? push;

  Widget _debugScreen(PushService? push) => kOpenAi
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
                          ? ProfileTab(push: push)
                          : kOpenNotif
                              ? NotificationsScreen()
                              : HomeScreen(push: push);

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
                  : s.needsSignupSuggestions
                    ? const LiveSignupSuggestions()
                    : _debugScreen(push),
    );
  }
}
