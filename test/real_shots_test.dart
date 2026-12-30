import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/chats_list.dart';
import 'package:app/screens/create_group.dart';
import 'package:app/screens/search_all.dart';
import 'package:app/screens/announcement_overlay.dart';
import 'package:app/screens/home_feed.dart';
import 'package:app/screens/profile.dart';
import 'package:app/screens/profile_info.dart';
import 'package:app/toast_designs.dart';
import 'package:app/screens/settings_v2.dart';
import 'package:app/screens/store.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '_harness.dart';

Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await box.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  late AppState s;

  Future<void> boot(WidgetTester t) async {
    await loadPreviewFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    s = AppState()
      ..me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'bio': 'بحب الكورة والمذاكرة', 'school': 'هندسة المنصورة', 'city': 'المحلة'}
      ..prefs = prefs
      ..ready = true;
    s.appearance = 2;
    s.setGlass(true);
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Widget app(Widget child) => RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: s,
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
            home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: child)),
          ),
        ),
      );

  Widget appLight(Widget child) => RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: s,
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
            home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: child)),
          ),
        ),
      );

  testWidgets('الفاتح - الرئيسية', (t) async {
    await boot(t);
    await t.pumpWidget(appLight(HomeTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_light_home');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الفاتح - حسابي', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    await t.pumpWidget(appLight(const ProfileTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_light_profile');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الرئيسية', (t) async {
    await boot(t);
    await t.pumpWidget(app(HomeTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_home');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الرئيسية عرض ٤١٢', (t) async {
    await boot(t);
    t.view.physicalSize = const Size(1236, 2340);
    await t.pumpWidget(app(HomeTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_home_412');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الرئيسية مقاس ٣٦٠×٧٣٠', (t) async {
    await boot(t);
    t.view.physicalSize = const Size(1080, 2191);
    await t.pumpWidget(app(HomeTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_home_360x730');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('إعلان في النص', (t) async {
    await boot(t);
    await t.pumpWidget(app(HomeTab()));
    await t.pump(const Duration(milliseconds: 400));
    showAnnouncementOverlay(t.element(find.byType(HomeTab)),
        title: 'إعلان تجريبي - اختبار تلقائي',
        body: 'ده إعلان تجربة بيتحذف في نفس الدقيقة. لو شفته يا ريت تقوللي.');
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    await shoot(t, 'real_ann_mid');
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_ann_open');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الشات', (t) async {
    await boot(t);
    await t.pumpWidget(app(ChatsTab2()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_chats');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('قايمة الشات بمعاينة آخر رسالة', (t) async {
    await boot(t);
    // صفوف زي اللي my_conversations بيرجّعها بالظبط (أعمدة last_*)، وبتتحوّل
    // بنفس الدالة اللي التطبيق بيستخدمها.
    s.convs = [
      convShape({'id': 33, 'type': 'dm', 'name': 'مساعد دايرة', 'other_id': 'a11a50f0-0000-4000-8000-000000000001',
        'unread': 0, 'members': 2, 'last_id': 252, 'last_text': 'اباقا', 'last_image': null, 'last_file': null,
        'last_sender': 'ABDO', 'last_at': '2026-12-16T04:21:09Z', 'pinned_at': '2026-12-16T04:00:00Z'}),
      convShape({'id': 32, 'type': 'dm', 'name': 'goo', 'other_id': '8a1d5e22-8266-4964-aec2-af8108b133f6',
        'unread': 2, 'members': 2, 'last_id': 253, 'last_text': 'ahla', 'last_image': null, 'last_file': null,
        'last_sender': 'goo', 'last_at': '2026-12-17T17:29:31Z', 'pinned_at': null}),
      convShape({'id': 44, 'type': 'dm', 'name': 'مراجع', 'other_id': '26277193-91c0-4a55-8a00-b0df132763e3',
        'unread': 0, 'members': 2, 'last_id': 258, 'last_text': '', 'last_image': 'chat/44/x.jpg', 'last_file': null,
        'last_sender': 'مراجع', 'last_at': '2026-12-17T16:10:00Z', 'pinned_at': null}),
      convShape({'id': 34, 'type': 'dm', 'name': 'ABDO', 'other_id': '6ff27a5c-db4a-4097-9d21-f7b755aa7cbe',
        'unread': 0, 'members': 2, 'last_id': null, 'last_text': null, 'last_image': null, 'last_file': null,
        'last_sender': null, 'last_at': null, 'pinned_at': null}),
      convShape({'id': 41, 'type': 'group', 'name': 'ععع', 'kind': 'area', 'photo': null,
        'unread': 4, 'members': 4, 'last_id': 257, 'last_text': '', 'last_image': null, 'last_file': null,
        'last_sender': 'medo', 'last_at': '2026-12-17T15:30:42Z', 'pinned_at': null}),
    ];
    await t.pumpWidget(app(ChatsTab2()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_chats_previews');
    await t.tap(find.text('مجموعات').first);
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_chats_groups');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('المتجر', (t) async {
    await boot(t);
    await t.pumpWidget(app(const StoreScreen()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_store');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('حسابي', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    await t.pumpWidget(app(const ProfileTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_profile');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('بلوك بيانات الحساب - ٣ تصاميم', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    for (final d in [1, 2, 3]) {
      kProfileInfoDesign = d;
      await t.pumpWidget(app(ProfileTab(key: ValueKey('p$d'))));
      await t.pump(const Duration(milliseconds: 400));
      await shoot(t, 'real_profile_d$d');
    }
    kProfileInfoDesign = 2;
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('رسايل الأسفل - ٣ ستايلات', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    Widget shell(int style) => Builder(builder: (c) => Stack(children: [
      const Positioned.fill(child: ProfileTab()),
      Positioned(left: 0, right: 0, bottom: 0,
          child: Align(alignment: Alignment.bottomCenter, child: floatingTabBar(c))),
      Positioned(left: 18, right: 18, bottom: toastBottom(c),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 330),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Material(
                  color: Colors.transparent,
                  child: ToastDesign(style: style, message: 'تم الحفظ', kind: ToastKind.done, onClose: () {}),
                ),
              ),
            ),
          )),
    ]));
    for (final d in [1, 2, 3]) {
      await t.pumpWidget(app(shell(d)));
      await t.pump(const Duration(milliseconds: 320));
      await shoot(t, 'real_toast_$d');
    }
    // شكلين علامة الصح للاختيار (من غير دايرة)
    kCheckShape = 1;
    await t.pumpWidget(app(shell(1)));
    await t.pump(const Duration(milliseconds: 320));
    await shoot(t, 'real_toast_check_1');
    kCheckShape = 2;
    await t.pumpWidget(app(shell(1)));
    await t.pump(const Duration(milliseconds: 320));
    await shoot(t, 'real_toast_check_2');
    kCheckShape = 1;
    await t.pumpWidget(app(shell(1)));
    await t.pump(const Duration(milliseconds: 320));
    await shoot(t, 'real_toast_final_dark');
    await t.pumpWidget(appLight(shell(1)));
    await t.pump(const Duration(milliseconds: 900));
    await shoot(t, 'real_toast_final_light_switch');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('رسالة الحفظ - فاتح', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    await t.pumpWidget(appLight(Builder(builder: (c) => Stack(children: [
      const Positioned.fill(child: ProfileTab()),
      Positioned(left: 0, right: 0, bottom: 0,
          child: Align(alignment: Alignment.bottomCenter, child: floatingTabBar(c))),
      Positioned(left: 18, right: 18, bottom: toastBottom(c),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 330),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Material(color: Colors.transparent,
                    child: ToastDesign(style: 1, message: 'تم الحفظ', kind: ToastKind.done, onClose: () {})),
              ),
            ),
          )),
    ]))));
    await t.pump(const Duration(milliseconds: 500));
    await shoot(t, 'real_toast_final_light');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الشريط - فاتح', (t) async {
    await boot(t);
    s.me = {
      'id': 'me', 'name': 'medo', 'username': 'abdulrahman', 'school': 'اجهور الثانوي',
      'city': 'اجهور الكبري', 'bio': 'بحب الكورة والمذاكرة · بشتغل في التصميم',
    };
    await t.pumpWidget(appLight(Builder(builder: (c) => Stack(children: [
      const Positioned.fill(child: ProfileTab()),
      Positioned(left: 0, right: 0, bottom: 0,
          child: Align(alignment: Alignment.bottomCenter, child: floatingTabBar(c))),
    ]))));
    await t.pump(const Duration(milliseconds: 600));
    await shoot(t, 'real_bar_light');
    // نفس الشريط وتاب تاني محدد، عشان الشكلين يبانوا
    gTab.value = 1;
    await t.pumpWidget(appLight(Builder(key: const ValueKey('sel2'), builder: (c) => Stack(children: [
      const Positioned.fill(child: ProfileTab()),
      Positioned(left: 0, right: 0, bottom: 0,
          child: Align(alignment: Alignment.bottomCenter, child: floatingTabBar(c))),
    ]))));
    await t.pump(const Duration(milliseconds: 600));
    await shoot(t, 'real_bar_light_sel2');
    gTab.value = 0;
    // نفس الشاشة في الغامق، للتأكيد إن الوضع الغامق زي ما هو
    await t.pumpWidget(app(Builder(key: const ValueKey('darkbar'), builder: (c) => Stack(children: [
      const Positioned.fill(child: ProfileTab()),
      Positioned(left: 0, right: 0, bottom: 0,
          child: Align(alignment: Alignment.bottomCenter, child: floatingTabBar(c))),
    ]))));
    await t.pump(const Duration(milliseconds: 600));
    await shoot(t, 'real_bar_dark');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('الإعدادات', (t) async {
    await boot(t);
    await t.pumpWidget(app(SettingsV2()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_settings');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('جروب جديد', (t) async {
    await boot(t);
    await t.pumpWidget(app(const CreateGroupScreen()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_group');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('تعديل الحساب', (t) async {
    await boot(t);
    await t.pumpWidget(app(const EditProfileScreen()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_edit_profile');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('البحث', (t) async {
    await boot(t);
    await t.pumpWidget(app(const SearchAllScreen()));
    await t.pump(const Duration(milliseconds: 300));
    await shoot(t, 'real_search_idle');
    await t.enterText(find.byType(TextField), 'احمد');
    await t.pump(const Duration(milliseconds: 600));
    await shoot(t, 'real_search_empty');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
