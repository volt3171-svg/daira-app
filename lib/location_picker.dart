import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'geo.dart';
import 'strings.dart';
import 'widgets.dart';

/// مكان اتاختار من الخريطة: الإحداثيات + العنوان الجاهز للكتابة في الخانة.
class PickedPlace {
  const PickedPlace({required this.lat, required this.lng, this.address = ''});
  final double lat;
  final double lng;
  final String address;
}

/// شاشة كاملة لاختيار مكان: بحث بالاسم، موقعك الحالي، ودبوس في النص بيتحرك
/// مع الخريطة أو بدوسة على المكان الصح.
///
/// الخريطة بلاطات OpenStreetMap من غير مفتاح، والبحث Photon وNominatim.
/// خرائط جوجل مش ممكن تختار مكان وترجّعه للتطبيق، فالدبوس هنا هو الطريقة
/// الوحيدة إن الخانة تتكتب لوحدها. بعد الحفظ، دوس على العنوان بيفتح خرائط
/// جوجل زي ما هو.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initial,
    this.geocoder,
    this.tileProvider,
    this.locate,
  });

  final PickedPlace? initial;

  /// للاختبارات والمعاينات: بديل للشبكة.
  final Geocode? geocoder;

  /// للاختبارات والمعاينات: بلاطات محفوظة بدل الشبكة.
  final TileProvider? tileProvider;

  /// للاختبارات والمعاينات: بديل لموقع الجهاز.
  final Future<LatLng?> Function()? locate;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

/// لون مصمت للكروت اللي فوق الخريطة: الزجاج الشفاف بيخلي الكلام فوق البلاطات
/// مش مقروء، فبنخلط لون الكارت مع لون الخلفية.
Color _panel(ThemeData t) {
  final dark = t.brightness == Brightness.dark;
  final base = t.cardTheme.color ?? t.colorScheme.surface;
  return Color.alphaBlend(base, dark ? const Color(0xFF0C1114) : const Color(0xFFFDFBF5));
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const _fallback = LatLng(30.0444, 31.2357); // القاهرة

  final _map = MapController();
  final _q = TextEditingController();
  late final Geocode _geo = widget.geocoder ?? Geocode();

  late LatLng _center = widget.initial == null ? _fallback : LatLng(widget.initial!.lat, widget.initial!.lng);
  late String _address = widget.initial?.address ?? '';

  List<PlaceHit> _hits = const [];
  bool _searching = false;
  bool _searchFailed = false;
  bool _addrBusy = false;
  bool _locating = false;
  String? _note;
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initial == null) {
      // بنجيب موقع الجهاز لوحده بس لو السماح متدي من قبل، من غير ما نسأل
      // المستخدم أول ما الشاشة تفتح. الزرار بيسأل لو محتاج.
      WidgetsBinding.instance.addPostFrameCallback((_) => _quietLocate());
    } else if (_address.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reverseCenter());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    _map.dispose();
    super.dispose();
  }

  String get _lang => gLang;

  Future<void> _quietLocate() async {
    if (widget.locate != null) return;
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.always && p != LocationPermission.whileInUse) return;
      await _goToMyLocation();
    } catch (_) {}
  }

  void _onQuery(String v) {
    _debounce?.cancel();
    final text = v.trim();
    if (text.length < 2) {
      setState(() {
        _hits = const [];
        _searching = false;
        _searchFailed = false;
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchFailed = false;
    });
    _debounce = Timer(const Duration(milliseconds: 450), () => _runSearch(text));
  }

  Future<void> _runSearch(String text) async {
    final seq = ++_seq;
    List<PlaceHit> hits = const [];
    var failed = false;
    try {
      hits = await _geo.search(text, lang: _lang, near: LatLngLike(_center.latitude, _center.longitude));
    } catch (_) {
      failed = true;
    }
    if (!mounted || seq != _seq) return;
    setState(() {
      _hits = hits;
      _searching = false;
      _searchFailed = failed || hits.isEmpty;
    });
  }

  void _pickHit(PlaceHit hit) {
    FocusScope.of(context).unfocus();
    setState(() {
      _hits = const [];
      _address = hit.label;
      _center = LatLng(hit.lat, hit.lng);
      _note = null;
    });
    _map.move(_center, 17);
  }

  Future<void> _reverseCenter() async {
    final seq = ++_seq;
    setState(() => _addrBusy = true);
    String? label;
    try {
      label = await _geo.reverse(_center.latitude, _center.longitude, lang: _lang);
    } catch (_) {
      label = null;
    }
    if (!mounted || seq != _seq) return;
    setState(() {
      _addrBusy = false;
      if (label != null && label.trim().isNotEmpty) {
        _address = label.trim();
        _note = null;
      } else {
        _note = T('lp_address_failed');
      }
    });
  }

  void _onMapEvent(MapEvent e) {
    if (e is! MapEventMoveEnd) return;
    final c = _map.camera.center;
    if ((c.latitude - _center.latitude).abs() < 0.00002 && (c.longitude - _center.longitude).abs() < 0.00002) return;
    _center = c;
    _reverseCenter();
  }

  Future<LatLng?> _deviceLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
    );
    return LatLng(pos.latitude, pos.longitude);
  }

  Future<void> _goToMyLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _note = null;
    });
    LatLng? point;
    try {
      point = await (widget.locate ?? _deviceLocation)();
    } catch (_) {
      point = null;
    }
    if (!mounted) return;
    setState(() => _locating = false);
    if (point == null) {
      setState(() => _note = T('lp_location_failed'));
      return;
    }
    setState(() {
      _center = point!;
      _hits = const [];
    });
    _map.move(point, 17);
    _reverseCenter();
  }

  void _confirm() {
    Navigator.pop(context, PickedPlace(
      lat: _center.latitude,
      lng: _center.longitude,
      address: _address.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(T('lp_title'))),
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: widget.initial == null ? 12.5 : 17,
            onTap: (_, point) {
              setState(() {
                _center = point;
                _hits = const [];
              });
              _map.move(point, _map.camera.zoom);
              _reverseCenter();
            },
            onMapEvent: _onMapEvent,
          ),
          children: [
            if (widget.tileProvider != null)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.daira.app',
                maxNativeZoom: 19,
                tileProvider: widget.tileProvider!,
              )
            else
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.daira.app',
                maxNativeZoom: 19,
              ),
          ],
        ),
        // الدبوس في نص الشاشة، والخريطة هي اللي بتتحرك تحته.
        IgnorePointer(
          child: Align(
            alignment: const Alignment(0, -0.18),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Icon(Icons.location_on_rounded, size: 46, color: kPink, shadows: const [
                Shadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 2)),
              ]),
            ),
          ),
        ),
        PositionedDirectional(
          top: 10,
          start: 12,
          end: 12,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _searchBox(t),
            if (_hits.isNotEmpty || _searchFailed || _searching) _suggestions(t),
          ]),
        ),
        PositionedDirectional(
          end: 14,
          bottom: 186,
          child: FloatingActionButton.small(
            heroTag: 'lp_my_location',
            tooltip: T('lp_my_location'),
            onPressed: _locating ? null : _goToMyLocation,
            child: _locating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded, size: 20),
          ),
        ),
        PositionedDirectional(start: 12, end: 12, bottom: 12, child: _bottomCard(t)),
      ]),
    );
  }

  Widget _searchBox(ThemeData t) {
    return Material(
      elevation: 3,
      shadowColor: const Color(0x66000000),
      borderRadius: BorderRadius.circular(16),
      color: _panel(t),
      child: TextField(
        controller: _q,
        onChanged: _onQuery,
        textInputAction: TextInputAction.search,
        onSubmitted: (v) {
          _debounce?.cancel();
          if (v.trim().length >= 2) _runSearch(v.trim());
        },
        decoration: InputDecoration(
          hintText: T('lp_search_hint'),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _q.text.isEmpty
              ? null
              : IconButton(
                  tooltip: T('w_clear'),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _q.clear();
                    _onQuery('');
                  },
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _suggestions(ThemeData t) {
    final rows = _hits.length;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        elevation: 3,
        shadowColor: const Color(0x66000000),
        borderRadius: BorderRadius.circular(16),
        color: _panel(t),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: _searching
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Row(children: [
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Text(T('lp_searching'), style: TextStyle(fontSize: 13, color: t.hintColor)),
                  ]),
                )
              : rows == 0
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                      child: Text(T('lp_no_results'), style: TextStyle(fontSize: 13, color: t.hintColor)),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: rows,
                      separatorBuilder: (_, __) => Divider(height: 1, color: t.dividerColor.withValues(alpha: .4)),
                      itemBuilder: (c, i) {
                        final h = _hits[i];
                        return ListTile(
                          dense: true,
                          leading: Icon(Icons.place_outlined, size: 20, color: t.hintColor),
                          title: Text(h.label, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, height: 1.35)),
                          onTap: () => _pickHit(h),
                        );
                      },
                    ),
        ),
      ),
    );
  }

  Widget _bottomCard(ThemeData t) {
    final hasAddress = _address.trim().isNotEmpty;
    return Material(
      elevation: 4,
      shadowColor: const Color(0x66000000),
      borderRadius: BorderRadius.circular(18),
      color: _panel(t),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.place_rounded, size: 18, color: kPrimary),
            ),
            const SizedBox(width: 8),
            Expanded(child: _addrBusy
              ? Row(children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Text(T('lp_getting_address'), style: TextStyle(fontSize: 13, color: t.hintColor)),
                ])
              : Text(
                  hasAddress ? _address : T('lp_drag_hint'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, height: 1.4, color: hasAddress ? null : t.hintColor,
                    fontWeight: hasAddress ? FontWeight.w600 : FontWeight.w400),
                )),
          ]),
          if (_note != null) ...[
            const SizedBox(height: 8),
            Text(_note!, style: const TextStyle(fontSize: 12, height: 1.4, color: kDanger)),
          ],
          const SizedBox(height: 6),
          Row(children: [
            Text(
              '${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 11.5, color: t.hintColor, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const Spacer(),
            // نسبة الخرائط لـ OpenStreetMap مطلوبة، ومكانها هنا تحت الخريطة على طول.
            Text('© OpenStreetMap', textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 10.5, color: t.hintColor.withValues(alpha: .85))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: SizedBox(height: 46, child: OutlinedButton.icon(
              onPressed: _locating ? null : _goToMyLocation,
              icon: const Icon(Icons.gps_fixed_rounded, size: 18),
              label: Text(T('lp_my_location'), maxLines: 1, overflow: TextOverflow.ellipsis),
            ))),
            const SizedBox(width: 10),
            Expanded(child: SizedBox(height: 46, child: FilledButton(
              onPressed: _addrBusy ? null : _confirm,
              child: Text(T('lp_confirm'), maxLines: 1, overflow: TextOverflow.ellipsis),
            ))),
          ]),
        ]),
      ),
    );
  }
}
