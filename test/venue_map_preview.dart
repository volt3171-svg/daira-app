// صفحة المكان على 360dp بالعربي والإنجليزي: خريطة صغيرة + عنوان بيتداس.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/screens/spots.dart';
import 'package:app/glass_theme.dart';
import 'package:app/strings.dart';
import '_harness.dart';

class _FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> spotDetail(int id) async => {
        'id': id,
        'name': 'كافيه النور',
        'name_en': 'Cafe El Noor',
        'kind': 'cafe',
        'area': 'المحلة الكبرى',
        'city': 'المحلة الكبرى',
        'address': 'شارع البحر، أمام مسجد النور، المحلة الكبرى',
        'address_en': 'El Bahr St, in front of El Noor Mosque, El Mahalla El Kubra',
        'lat': 30.9706,
        'lng': 31.1669,
        'hours': '٩ ص - ١٢ م',
        'opens_at': '09:00:00',
        'closes_at': '00:00:00',
        'price_range': 'cheap',
        'noise': 'quiet',
        'description': 'مكان هادي للمذاكرة، واي فاي وكهربا.',
        'description_en': 'A quiet place to study, with Wi-Fi and power sockets.',
        'avg_stars': 4.4,
        'ratings_count': 2,
        'ratings': [
          {'id': 1, 'stars': 5, 'comment': 'هادي جدًا والفاي واي سريع', 'name': 'مصطفى سيد', 'photo': null, 'created_at': '2026-12-10T18:00:00Z'},
          {'id': 2, 'stars': 4, 'comment': 'مكان حلو بس زحمة بعد العصر', 'name': 'كريم فتحي', 'photo': null, 'created_at': '2026-12-11T20:00:00Z'},
        ],
        'my_fav': false,
        'my_rating': null,
        'features': ['wifi', 'quiet'],
        'map_url': '',
      };
}

class _P extends AppState {
  final _f = _FakeApi();
  _P(String l) {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'abdo', 'role': 'user'};
    lang = l;
    gLang = l;
    ready = true;
  }
  @override
  Api get api => _f;
}

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final img = await b.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('venue screen $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final st = _P(lang)..prefs = prefs;
      gGlass.value = true;
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final shot = FileImage(File('/tmp/venue-map.png'));
      await t.runAsync(() async {
        await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: ChangeNotifierProvider<AppState>.value(
          value: st,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: harnessTheme(),
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Directionality(
              textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: GlassBackground(child: SpotScreen(id: 1, mapPreviewImage: shot)),
            ),
          ),
        ),
        ));
        await Future.delayed(const Duration(milliseconds: 300));
      });
      // نفك تشفير صورة الخريطة في الكاش بنفس المفتاح اللي الويدجت بيستخدمه
      await t.runAsync(() async {
        await precacheImage(shot, t.element(find.byType(SpotScreen)));
      });
      await t.pump();
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      if (lang == 'ar') {
        expect(find.text('تقييمين'), findsOneWidget);
        expect(find.text('2'), findsNothing);
      } else {
        expect(find.text('2'), findsOneWidget);
        expect(find.text('ratings'), findsOneWidget);
      }
      await _shoot(t, '/tmp/venue-$lang.png');
    });
  }
}
