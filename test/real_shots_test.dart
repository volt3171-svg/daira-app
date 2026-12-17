import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/chats_list.dart';
import 'package:app/screens/create_group.dart';
import 'package:app/screens/search_all.dart';
import 'package:app/screens/announcement_overlay.dart';
import 'package:app/screens/home_feed.dart';
import 'package:app/screens/profile.dart';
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

  testWidgets('المتجر', (t) async {
    await boot(t);
    await t.pumpWidget(app(const StoreScreen()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_store');
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('حسابي', (t) async {
    await boot(t);
    await t.pumpWidget(app(const ProfileTab()));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, 'real_profile');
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
