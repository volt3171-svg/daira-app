import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/api.dart';
import 'package:app/screens/plus.dart';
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
  var active = false;
  var expired = false;
  var pending = false;
  var starts = 0;
  Map<String, dynamic>? submitted;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.invalid',
      publishableKey: 'test-only',
      httpClient: MockClient((r) async {
        Object body = switch (r.url.pathSegments.last) {
          'my_plus' => {
            'plan': active ? 'monthly' : 'free',
            'price_monthly': '49',
            'price_quarterly': '129',
            'vodafone': 'DEMO-VODAFONE',
            'instapay': 'DEMO-INSTAPAY',
            'days_left': active ? 7 : 0,
            'plan_until': active
                ? DateTime.now().add(const Duration(days: 7)).toIso8601String()
                : null,
            'daily_used': 64,
            'daily_limit': active ? 250 : 50,
            'period_used': 1180,
            'period_limit': active ? 7500 : 1500,
            'period_days': 30,
            'last_request': pending ? {'status': 'pending'} : null,
          },
          'plus_plan_limits' => {
            'ai_free_daily': 50,
            'ai_free_monthly': 1500,
            'ai_plus_daily': 250,
            'ai_plus_monthly': 7500,
            'ai_plus_quarterly': 22500,
          },
          'plus_trial_status' => {
            'active': active,
            'eligible': !active && !expired && !pending,
          },
          'plus_trial_start' => () {
            starts++;
            active = true;
            return {'active': true};
          }(),
          'my_entitlements' => {'tier': 'plus'},
          'plus_submit' => () {
            submitted = jsonDecode(r.body) as Map<String, dynamic>;
            pending = true;
            return {'ok': true};
          }(),
          _ => {},
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode(body)),
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });

  testWidgets(
    'Plus design A, query-backed prices, separate checkout, and one-time trial',
    (t) async {
      await loadPreviewFonts();
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState();
      Future<void> open() async {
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
                home: Builder(
                  builder: (c) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(c).push(
                        MaterialPageRoute(builder: (_) => const PlusScreen()),
                      ),
                      child: const Text('افتح'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('افتح'));
        await t.pumpAndSettle();
      }

      Future<void> snap(String name) async {
        if (Platform.environment['PLUS_SCREENSHOTS'] != '1') return;
        await t.runAsync(() async {
          final image = await t
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('shot')),
              )
              .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '/tmp/plus-$name.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await open();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('٤٩'), findsOneWidget);
      expect(find.textContaining('٢٥٠ رسالة'), findsOneWidget);
      await snap('free');
      await t.tap(find.text('٣ شهور'));
      await t.pumpAndSettle();
      expect(find.text('١٢٩'), findsOneWidget);
      await t.tap(find.text('كمّل الدفع'));
      await t.pumpAndSettle();
      expect(find.text('الدفع'), findsOneWidget);
      expect(find.textContaining('ابعت الطلب · ١٢٩'), findsOneWidget);
      expect(find.text('DEMO-VODAFONE'), findsOneWidget);
      await t.tap(find.text('إنستاباي'));
      await t.pumpAndSettle();
      expect(find.text('DEMO-INSTAPAY'), findsOneWidget);
      await snap('payment');
      await t.tap(find.byIcon(Icons.arrow_forward_rounded));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      final trial = find.text('جرّب بلس ٧ أيام ببلاش');
      await t.ensureVisible(trial);
      await t.tap(trial);
      await t.pumpAndSettle();
      expect(starts, 1);
      expect(trial, findsNothing);
      expect(find.text('تجربة بلس المجانية'), findsOneWidget);
      await snap('trial');
      expired = true;
      active = false;
      await open();
      expect(trial, findsNothing);
      expect(find.text('مجانية'), findsWidgets);
      await t.tap(find.text('كمّل الدفع'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'QA-REFERENCE');
      await t.tap(find.textContaining('ابعت الطلب · ٤٩'));
      await t.pumpAndSettle();
      expect(submitted?['p_kind'], 'monthly');
      expect(submitted?['p_method'], 'vodafone');
      expect(submitted?['p_ref'], 'QA-REFERENCE');
      expect(find.byType(TextField), findsNothing);
    },
  );
}
