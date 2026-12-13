// معاينات اختيار المكان على الخريطة + حقول الوقت، عربي وإنجليزي على 360dp.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/geo.dart';
import 'package:app/location_picker.dart';
import 'package:app/screens/my_places.dart';
import 'package:app/strings.dart';
import 'package:app/widgets.dart';
import '_harness.dart';

/// بلاطة رمادية بدل الشبكة في المعاينة.
const _tileB64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR4nGO4dO0eVsQwtCQAF3mhgdEG5/0AAAAASUVORK5CYII=';

class _FakeTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(base64Decode(_tileB64));
}

class _FakeGeo extends Geocode {
  @override
  Future<List<PlaceHit>> search(String text, {String lang = 'ar', int limit = 8, LatLngLike? near}) async {
    if (lang == 'ar') {
      return const [
        PlaceHit(label: 'مكتبة المحلة العامة، شارع طلعت حرب، المحلة الكبرى، مصر', lat: 30.96901, lng: 31.16913),
        PlaceHit(label: 'مكتبة النور، شارع البحر، المحلة الكبرى، مصر', lat: 30.97120, lng: 31.16540),
        PlaceHit(label: 'مكتبة الأمل، شارع سعد زغلول، المحلة الكبرى، مصر', lat: 30.96680, lng: 31.17220),
      ];
    }
    return const [
      PlaceHit(label: 'El Mahalla Public Library, Talaat Harb St, El Mahalla El Kubra, Egypt', lat: 30.96901, lng: 31.16913),
      PlaceHit(label: 'Al Nour Bookshop, El Bahr St, El Mahalla El Kubra, Egypt', lat: 30.97120, lng: 31.16540),
    ];
  }

  @override
  Future<String?> reverse(double lat, double lng, {String lang = 'ar'}) async => lang == 'ar'
      ? 'شارع طلعت حرب، المحلة الكبرى، محافظة الغربية، مصر'
      : 'Talaat Harb St, El Mahalla El Kubra, Gharbia, Egypt';
}

class _FakeApi extends Api {}

class _P extends AppState {
  final _f = _FakeApi();
  _P(String l) {
    me = {'id': 'me', 'name': 'ABDO', 'username': 'uls', 'role': 'user', 'photo': null};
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
      File(path).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });

Widget _wrap(AppState st, String lang, Widget child) => RepaintBoundary(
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
            child: child,
          ),
        ),
      ),
    );

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('location picker $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.pumpWidget(_wrap(st, lang, LocationPickerScreen(
        geocoder: _FakeGeo(),
        tileProvider: _FakeTiles(),
        locate: () async => const LatLng(30.9706, 31.1669),
      )));
      await t.pump();

      // نص البحث + النتايج
      await t.enterText(find.byType(TextField), lang == 'ar' ? 'مكتبة المحلة' : 'Mahalla library');
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 100));
      await _shoot(t, '/tmp/picker-search-$lang.png');

      // اختيار أول نتيجة
      await t.tap(find.textContaining(lang == 'ar' ? 'مكتبة المحلة العامة' : 'El Mahalla Public Library'));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await _shoot(t, '/tmp/picker-picked-$lang.png');
    });

    testWidgets('time fields $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      t.view.physicalSize = const Size(360, 300);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.pumpWidget(_wrap(st, lang, Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Time12Field(label: T('place_opens'), value: '10:00', onChanged: (_) {})),
              const SizedBox(width: 10),
              Expanded(child: Time12Field(label: T('place_closes'), value: '23:00', onChanged: (_) {})),
            ]),
            const SizedBox(height: 14),
            // أسوأ حالة: 12:45 واللافتة الأطول
            Row(children: [
              Expanded(child: Time12Field(label: T('place_opens'), value: '12:45', onChanged: (_) {})),
              const SizedBox(width: 10),
              Expanded(child: Time12Field(label: T('place_closes'), value: '00:05', onChanged: (_) {})),
            ]),
          ]),
        ),
      )));
      await t.pump();
      await _shoot(t, '/tmp/time-fields-$lang.png');
    });

    testWidgets('place form address row $lang', (t) async {
      await loadPreviewFonts();
      SharedPreferences.setMockInitialValues({});
      final st = _P(lang)..prefs = await SharedPreferences.getInstance();
      t.view.physicalSize = const Size(360, 1500);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.pumpWidget(_wrap(st, lang, PlaceFormScreen(types: [
        {'id': 1, 'label_ar': 'كافيه', 'label_en': 'Cafe', 'key': 'cafe', 'icon': null},
      ])));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      await _shoot(t, '/tmp/place-form-$lang.png');
    });
  }
}
