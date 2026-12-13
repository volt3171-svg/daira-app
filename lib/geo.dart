import 'dart:convert';

import 'package:http/http.dart' as http;

/// نتيجة بحث في الخريطة: نص جاهز للعرض + إحداثيات.
class PlaceHit {
  const PlaceHit({required this.label, required this.lat, required this.lng});
  final String label;
  final double lat;
  final double lng;
}

/// نقطة بسيطة للتحيز في البحث، من غير ما نجرّ latlong2 جوه الملف ده.
class LatLngLike {
  const LatLngLike(this.lat, this.lng);
  final double lat;
  final double lng;
  String get key => '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
}

/// بحث عن الأماكن والعنوان العكسي، من غير مفتاح ومن غير كارت.
///
/// Photon (photon.komoot.io) هو الأساس، وNominatim احتياطي لو Photon وقع أو
/// رجّع فاضي. الاتنين مجانيين وبيمشوا على سياسة استخدام عامة، فبنحترمها:
/// كاش في الذاكرة لكل نص بحث وعنوان، وبصمة تطبيق في الهيدر، وطلب واحد كل
/// ثانية على Nominatim بالكتير. مفيش أي حاجة بتتبعت غير النص اللي المستخدم
/// كتبه أو الإحداثيات اللي اختارها.
class Geocode {
  Geocode({http.Client? client}) : _c = client ?? http.Client();

  final http.Client _c;

  static const _ua = 'Daira/1.0 (com.daira.app)';
  static const _photon = 'https://photon.komoot.io';
  static const _nominatim = 'https://nominatim.openstreetmap.org';
  static const _cacheCap = 300;
  static const _timeout = Duration(seconds: 8);

  final Map<String, List<PlaceHit>> _searches = {};
  final Map<String, String> _reverses = {};
  DateTime _lastNominatim = DateTime.fromMillisecondsSinceEpoch(0);

  /// بحث بالاسم، بيرجع لحد [limit] نتيجة. فاضي معناها مفيش نتايج أو الشبكة وقعت.
  ///
  /// [near] بيخلي النتايج القريبة من النقطة دي تطلع الأول (تحيز مش فلتر).
  /// ملاحظة: Photon مابيدعمش عربي في باراميتر lang ويرجع فاضي لو اتبعت، فمابنبعتهوش،
  /// والأسماء بترجع زي ما هي في OSM (عربي لمصر مثلًا).
  Future<List<PlaceHit>> search(String text, {String lang = 'ar', int limit = 8, LatLngLike? near}) async {
    final q = text.trim();
    if (q.length < 2) return const [];
    final key = 'q|$lang|${q.toLowerCase()}|${near?.key ?? ''}';
    final cached = _searches[key];
    if (cached != null) return cached;

    var out = const <PlaceHit>[];
    try {
      out = await _photonSearch(q, lang, limit, near);
    } catch (_) {
      out = const [];
    }
    if (out.isEmpty) {
      try {
        out = await _nominatimSearch(q, lang, limit);
      } catch (_) {
        out = const [];
      }
    }
    _put(_searches, key, out);
    return out;
  }

  /// العنوان اللي تحت الدبوس. null معناها مفيش عنوان للشبكة أو النقطة دي.
  Future<String?> reverse(double lat, double lng, {String lang = 'ar'}) async {
    final key = 'r|$lang|${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    final cached = _reverses[key];
    if (cached != null) return cached;

    String? out;
    try {
      out = await _photonReverse(lat, lng, lang);
    } catch (_) {
      out = null;
    }
    if (out == null || out.trim().isEmpty) {
      try {
        out = await _nominatimReverse(lat, lng, lang);
      } catch (_) {
        out = null;
      }
    }
    if (out != null && out.trim().isNotEmpty) _put(_reverses, key, out.trim());
    return out?.trim();
  }

  void _put<T>(Map<String, T> map, String key, T value) {
    if (map.length >= _cacheCap) map.remove(map.keys.first);
    map[key] = value;
  }

  Future<void> _gateNominatim() async {
    final since = DateTime.now().difference(_lastNominatim);
    const gap = Duration(milliseconds: 1100);
    if (since < gap) await Future<void>.delayed(gap - since);
    _lastNominatim = DateTime.now();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri, {bool nominatim = false}) async {
    if (nominatim) await _gateNominatim();
    final r = await _c.get(uri, headers: const {
      'User-Agent': _ua,
      'Accept': 'application/json',
    }).timeout(_timeout);
    if (r.statusCode != 200) throw Exception('http ${r.statusCode}');
    final body = jsonDecode(utf8.decode(r.bodyBytes));
    if (body is! Map<String, dynamic>) throw Exception('bad body');
    return body;
  }

  Future<List<PlaceHit>> _photonSearch(String q, String lang, int limit, LatLngLike? near) async {
    final uri = Uri.parse('$_photon/api/').replace(queryParameters: {
      'q': q,
      'limit': '$limit',
      if (near != null) 'lat': '${near.lat}',
      if (near != null) 'lon': '${near.lng}',
    });
    final j = await _getJson(uri);
    final out = <PlaceHit>[];
    for (final f in (j['features'] as List?) ?? const []) {
      final hit = _fromPhoton(f, lang);
      if (hit != null) out.add(hit);
    }
    return _unique(out);
  }

  Future<String?> _photonReverse(double lat, double lng, String lang) async {
    final uri = Uri.parse('$_photon/reverse').replace(queryParameters: {
      'lat': '$lat',
      'lon': '$lng',
    });
    final j = await _getJson(uri);
    final features = (j['features'] as List?) ?? const [];
    if (features.isEmpty) return null;
    return _fromPhoton(features.first, lang)?.label;
  }

  Future<List<PlaceHit>> _nominatimSearch(String q, String lang, int limit) async {
    final uri = Uri.parse('$_nominatim/search').replace(queryParameters: {
      'q': q,
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '$limit',
      'accept-language': lang,
    });
    final r = await _c.get(uri, headers: const {
      'User-Agent': _ua,
      'Accept': 'application/json',
    }).timeout(_timeout);
    if (r.statusCode != 200) throw Exception('http ${r.statusCode}');
    final list = jsonDecode(utf8.decode(r.bodyBytes));
    if (list is! List) throw Exception('bad body');
    final out = <PlaceHit>[];
    for (final e in list) {
      if (e is! Map) continue;
      final lat = double.tryParse('${e['lat'] ?? ''}');
      final lng = double.tryParse('${e['lon'] ?? ''}');
      final name = '${e['display_name'] ?? ''}'.trim();
      if (lat == null || lng == null || name.isEmpty) continue;
      out.add(PlaceHit(label: name, lat: lat, lng: lng));
    }
    return _unique(out);
  }

  Future<String?> _nominatimReverse(double lat, double lng, String lang) async {
    final uri = Uri.parse('$_nominatim/reverse').replace(queryParameters: {
      'lat': '$lat',
      'lon': '$lng',
      'format': 'jsonv2',
      'accept-language': lang,
    });
    final j = await _getJson(uri, nominatim: true);
    final name = '${j['display_name'] ?? ''}'.trim();
    return name.isEmpty ? null : name;
  }

  PlaceHit? _fromPhoton(Object? feature, String lang) {
    if (feature is! Map) return null;
    final g = feature['geometry'];
    if (g is! Map) return null;
    final c = g['coordinates'];
    if (c is! List || c.length < 2) return null;
    final lng = (c[0] as num?)?.toDouble();
    final lat = (c[1] as num?)?.toDouble();
    if (lat == null || lng == null) return null;

    final p = (feature['properties'] as Map?) ?? const {};
    String? pick(String k) {
      final v = p[k];
      if (v == null) return null;
      final t = '$v'.trim();
      return t.isEmpty ? null : t;
    }

    final sep = lang == 'ar' ? '، ' : ', ';
    final name = pick('name');
    final street = [pick('street'), pick('housenumber')].whereType<String>().join(' ');
    final parts = <String>[];
    void add(String? v) {
      if (v != null && v.isNotEmpty && !parts.contains(v)) parts.add(v);
    }

    add(name);
    if (street.isNotEmpty && street != name) add(street);
    add(pick('district'));
    add(pick('city'));
    add(pick('state'));
    add(pick('country'));
    if (parts.isEmpty) return null;
    return PlaceHit(label: parts.join(sep), lat: lat, lng: lng);
  }

  List<PlaceHit> _unique(List<PlaceHit> list) {
    final seen = <String>{};
    final out = <PlaceHit>[];
    for (final h in list) {
      final k = h.label;
      if (seen.add(k)) out.add(h);
    }
    return out;
  }
}
