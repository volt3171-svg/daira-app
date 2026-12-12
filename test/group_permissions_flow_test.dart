import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/ink_switch.dart';
import 'package:app/screens/chat.dart';
import 'package:app/screens/group_info_v2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var locked = false;
  var role = 'admin';
  var promoted = false;
  const owner = 'owner', admin = 'admin', member = 'member';
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.invalid',
      publishableKey: 'test-only',
      httpClient: MockClient((r) async {
        final data = switch (r.url.pathSegments.last) {
          'group_info' => {
            'name': 'بيانات تجريبية',
            'my_role': role,
            'member_count': 3,
            'member_list': [
              {'id': owner, 'name': 'محمود علي', 'role': 'admin'},
              {'id': admin, 'name': 'سلمى عادل', 'role': 'admin'},
              {
                'id': member,
                'name': 'كريم حسن',
                'role': promoted ? 'admin' : 'member',
              },
            ],
          },
          'group_permissions' => {
            'admins_only': locked,
            'my_role': role,
            'owner_id': owner,
          },
          'set_group_admins_only' => () {
            locked = jsonDecode(r.body)['p_enabled'] == true;
            return null;
          }(),
          'set_group_member_admin' => () {
            final b = jsonDecode(r.body);
            promoted = b['p_admin'] == true && b['p_uid'] == member;
            return null;
          }(),
          'messages' || 'members' => [],
          _ => null,
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode(data)),
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
  testWidgets(
    'owner is protected, admin can lock and promote, member sees read-only composer',
    (t) async {
      if (Platform.environment['GROUP_SCREENSHOTS'] == '1') await loadPreviewFonts();
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState()..me = {'id': admin};
      Future<void> mount(Widget child) async {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('shot'),
            child: ChangeNotifierProvider.value(
              value: app,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: harnessTheme(),
                locale: const Locale('ar'),
                supportedLocales: const [Locale('ar'), Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: child,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      Future<void> snap(String label) async {
        if (Platform.environment['GROUP_SCREENSHOTS'] != '1') return;
        await t.runAsync(() async {
          final image = await t
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('shot')),
              )
              .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '/downloads/group136-$label.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await mount(const GroupInfoV2(convId: 19));
      await t.ensureVisible(find.byType(InkSwitch));
      await snap('switch-off');
      await t.tap(find.byType(InkSwitch));
      await t.pump();
      await t.pump(const Duration(milliseconds: 140));
      await snap('switch-moving');
      await t.pumpAndSettle();
      expect(locked, true);
      await snap('settings');
      await t.scrollUntilVisible(
        find.text('مالك الجروب'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('محمود علي'),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(PopupMenuButton<String>),
        ),
        findsNothing,
      );
      await t.scrollUntilVisible(
        find.byType(PopupMenuButton<String>),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byType(PopupMenuButton<String>));
      await t.pumpAndSettle();
      await snap('promote');
      await t.tap(find.text('خليه أدمن'));
      await t.pumpAndSettle();
      expect(promoted, true);
      role = 'member';
      app.me = {'id': member};
      await mount(
        const ChatScreen(
          conv: {
            'id': 19,
            'type': 'group',
            'name': 'بيانات تجريبية',
            'kind': 'interest',
            'members': 3,
          },
        ),
      );
      expect(find.byType(ChatComposer), findsNothing);
      expect(
        find.text('الأدمنين بس اللي يقدروا يبعتوا دلوقتي'),
        findsOneWidget,
      );
      await snap('locked');
      locked = false;
      app.events.add({'type': 'group_permissions', 'conv_id': 19});
      await t.pumpAndSettle();
      expect(find.byType(ChatComposer), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    },
  );
}
