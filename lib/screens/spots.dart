import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../widgets.dart';
import '../moments.dart';
import '../maps_link.dart';
import '../share_sheet.dart';
import '../strings.dart';
import '../place_names.dart';
import '../venue_map_card.dart';
import '../glass_theme.dart';

/// نقطة فاصلة مرسومة. النقطة الوسطى (·) والنجمة (★) مش موجودين في خط النص
/// العربي اللي التطبيق بيستخدمه، فبيطلعوا مربع فاضي، فبنرسمهم ويدجت.
Widget _dot(Color c) => Container(
  width: 3,
  height: 3,
  margin: const EdgeInsets.symmetric(horizontal: 6),
  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
);

double _avgOf(dynamic v) =>
    (v is num) ? v.toDouble() : double.tryParse('${v ?? 0}') ?? 0;
int _countOf(dynamic v) =>
    (v is num) ? v.toInt() : int.tryParse('${v ?? 0}') ?? 0;

/// سطر التقييم: متوسط التقييم وعدده.
Widget _ratingLine(
  BuildContext context,
  dynamic avg,
  dynamic count,
  AppState s, {
  double size = 13,
}) {
  final hint = Theme.of(context).hintColor;
  final c = _countOf(count);
  if (c == 0)
    return Text(
      s.t('no_ratings'),
      style: TextStyle(fontSize: size, color: hint),
    );
  // الرقم بس: النجوم فوقه في صف لوحدها، فنجمة تانية هنا مكررة.
  final value = Text(
    _avgOf(avg).toStringAsFixed(1),
    style: TextStyle(fontSize: size, color: hint),
  );
  // الرقم والكلمة كل واحد عنصر لوحده: في جملة واحدة الأرقام اللاتينية بتتقلب
  // لآخر السطر في العربي، فبتتقري «تقييم 18» بدل «18 تقييم».
  final ar = s.lang == 'ar';
  final style = TextStyle(fontSize: size, color: hint);
  final counted = ar && c <= 2
      ? Text(s.t(c == 1 ? 'ratings_one' : 'ratings_two'), style: style)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$c', style: style),
            const SizedBox(width: 4),
            Text(
              s.t(ar && c <= 10 ? 'ratings_few' : 'ratings_n'),
              style: style,
            ),
          ],
        );
  final rtl = Directionality.of(context) == TextDirection.rtl;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: rtl ? [counted, _dot(hint), value] : [value, _dot(hint), counted],
  );
}

/// سطر زي «المنطقة · المحافظة» بفاصل مرسوم.
Widget _metaLine(
  BuildContext context,
  List<Object?> parts, {
  double size = 13,
}) {
  final items = <String>[];
  for (final e in parts) {
    final v = areaName('${e ?? ''}');
    if (v.isNotEmpty && !items.contains(v)) items.add(v);
  }
  final hint = Theme.of(context).hintColor;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) _dot(hint),
        Flexible(
          child: Text(
            items[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: size, color: hint),
          ),
        ),
      ],
    ],
  );
}

List<int>? _clockOf(Object? v) {
  final parts = '${v ?? ''}'.trim().split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return [h, m];
}

String _clockText(int h, int m, bool ar) {
  final pm = h >= 12;
  var hh = h % 12;
  if (hh == 0) hh = 12;
  final suffix = ar ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  return m == 0 ? '$hh $suffix' : '$hh:${m.toString().padLeft(2, '0')} $suffix';
}

/// المواعيد من وقت الفتح والقفل المخزنين، وكل لغة بتصيغها لنفسها.
/// النص القديم (hours) مكتوب عربي، فمابنعرضهوش في الإنجليزي.
String _hoursText(Map v, AppState s) {
  final ar = s.lang == 'ar';
  final o = _clockOf(v['opens_at']), c = _clockOf(v['closes_at']);
  if (o != null && c != null)
    return '${_clockText(o[0], o[1], ar)} - ${_clockText(c[0], c[1], ar)}';
  final legacy = '${v['hours'] ?? ''}'.trim();
  return ar ? legacy : '';
}

/// شريحة ميزة (واي فاي/كهربا/الصوت). القيمة الخام عمرها ما بتوصل للشاشة.
Widget _noiseTag(Map v, AppState s) {
  final n = '${v['noise'] ?? ''}'.trim();
  if (n.isEmpty) return const SizedBox.shrink();
  final icon = n == 'quiet'
      ? Icons.volume_off_rounded
      : n == 'moderate'
      ? Icons.volume_down_rounded
      : Icons.volume_up_rounded;
  return _tag(enumLabel('noise', n), icon, on: n != 'lively');
}

Widget _starRow(double v, {double size = 16}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 1; i <= 5; i++)
      Icon(
        i <= v.round() ? Icons.star_rounded : Icons.star_border_rounded,
        size: size,
        color: const Color(0xFFFFB020),
      ),
  ],
);

Widget _tag(String label, IconData icon, {bool on = true}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: BoxDecoration(
    color: (on ? kSlate : Colors.grey).withOpacity(0.16),
    borderRadius: BorderRadius.circular(99),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: on ? kSlate : Colors.grey),
      const SizedBox(width: 4),
      Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: on ? kSlate : Colors.grey,
        ),
      ),
    ],
  ),
);

/// Study spots directory: search, filters, favorites.
class StudySpotsScreen extends StatefulWidget {
  const StudySpotsScreen({super.key});
  @override
  State<StudySpotsScreen> createState() => _StudySpotsScreenState();
}

class _StudySpotsScreenState extends State<StudySpotsScreen> {
  final q = TextEditingController();
  bool? wifi;
  bool? power;
  String? noise;
  bool? free;
  List<Map<String, dynamic>>? list;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    if (mounted) setState(() => busy = true);
    try {
      final r = await s.api.spots(
        q: q.text.trim(),
        wifi: wifi,
        power: power,
        noise: noise,
        free: free,
      );
      if (mounted) setState(() => list = r);
    } catch (e) {
      if (mounted) {
        setState(() => list ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: Text(s.t('study_spots')),
        actions: [
          IconButton(
            tooltip: s.t('my_favs'),
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MyFavoriteSpotsScreen(),
                ),
              );
              load();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              controller: q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => load(),
              onChanged: (_) {
                if (q.text.trim().length >= 2 || q.text.isEmpty) load();
              },
              decoration: InputDecoration(
                hintText: s.t('search_spots'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: q.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          q.clear();
                          load();
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: FilterChip(
                    label: Text(s.t('f_wifi')),
                    selected: wifi == true,
                    onSelected: (v) {
                      setState(() => wifi = v ? true : null);
                      load();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: FilterChip(
                    label: Text(s.t('f_power')),
                    selected: power == true,
                    onSelected: (v) {
                      setState(() => power = v ? true : null);
                      load();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: FilterChip(
                    label: Text(s.t('f_quiet')),
                    selected: noise == 'quiet',
                    onSelected: (v) {
                      setState(() => noise = v ? 'quiet' : null);
                      load();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: FilterChip(
                    label: Text(s.t('f_free')),
                    selected: free == true,
                    onSelected: (v) {
                      setState(() => free = v ? true : null);
                      load();
                    },
                  ),
                ),
              ],
            ),
          ),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              child: list == null
                  ? const Center(child: DairaLoader())
                  : list!.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(
                          height: 380,
                          child: EmptyState(
                            Icons.menu_book_outlined,
                            s.t(
                              q.text.trim().isEmpty ? 'no_spots' : 'no_nearby',
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        kTabBarListPad,
                      ),
                      itemCount: list!.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = list![i];
                        final offer = p['offer'];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SpotScreen(id: (p['id'] as num).toInt()),
                                ),
                              );
                              load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          color: accentOn(
                                            context,
                                          ).withOpacity(0.18),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.menu_book_rounded,
                                          color: accentOn(context),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              LField(p, 'name'),
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            _metaLine(context, [
                                              p['area'],
                                              p['city'],
                                            ], size: 12.5),
                                          ],
                                        ),
                                      ),
                                      if (p['my_fav'] == true)
                                        const Icon(
                                          Icons.bookmark_rounded,
                                          size: 18,
                                          color: kPink,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      _ratingLine(
                                        context,
                                        p['avg_stars'],
                                        p['ratings'],
                                        s,
                                        size: 12.5,
                                      ),
                                      const Spacer(),
                                      Text(
                                        enumLabel('price', p['price_range']),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (p['wifi'] == true)
                                        _tag(s.t('f_wifi'), Icons.wifi_rounded),
                                      if (p['power'] == true)
                                        _tag(
                                          s.t('f_power'),
                                          Icons.power_rounded,
                                        ),
                                      _noiseTag(p, s),
                                    ],
                                  ),
                                  if (offer != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accentOn(
                                            context,
                                          ).withOpacity(0.14),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.local_offer_rounded,
                                              size: 14,
                                              color: accentOn(context),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                '$offer',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: accentOn(context),
                                                ),
                                                maxLines: 2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class SpotScreen extends StatefulWidget {
  /// للاختبارات والمعاينات بس: صورة خريطة محفوظة بدل الشبكة.
  final ImageProvider? mapPreviewImage;
  final int id;
  const SpotScreen({super.key, required this.id, this.mapPreviewImage});
  @override
  State<SpotScreen> createState() => _SpotScreenState();
}

class _SpotScreenState extends State<SpotScreen> {
  Map<String, dynamic>? d;
  bool busy = false;
  int picked = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.spotDetail(widget.id);
      if (mounted)
        setState(() {
          d = r;
          picked = ((r['my_rating']?['stars']) ?? 0) as int;
        });
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    }
  }

  Future<void> _fav() async {
    final s = context.read<AppState>();
    final on = d?['my_fav'] != true;
    setState(() => busy = true);
    try {
      final v = await s.api.setSpotFavorite(widget.id, on);
      if (mounted) {
        setState(() => d!['my_fav'] = v);
        toast(
          context,
          s.t(v ? 'fav_added' : 'fav_removed'),
          kind: ToastKind.done,
        );
      }
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _rate() async {
    final s = context.read<AppState>();
    if (picked < 1) {
      toast(context, s.t('rate_spot'), kind: ToastKind.error);
      return;
    }
    final c = TextEditingController(
      text: '${d?['my_rating']?['comment'] ?? ''}',
    );
    final ok = await dairaAsk(
      context,
      s,
      title: s.t('rate_spot'),
      okLabel: s.t('rate_now'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    i <= picked
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: const Color(0xFFFFB020),
                    size: 30,
                  ),
                  onPressed: () {
                    setState(() => picked = i);
                    Navigator.pop(context, false);
                    _rate();
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: c,
            maxLength: 300,
            maxLines: 3,
            decoration: InputDecoration(hintText: s.t('comment_optional')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await s.api.rateSpot(widget.id, picked, c.text.trim());
      if (mounted) toast(context, s.t('rating_saved'), kind: ToastKind.done);
      load();
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _report(int ratingId) async {
    final s = context.read<AppState>();
    final c = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: s.t('report_rating'),
      child: TextField(
        controller: c,
        maxLength: 500,
        maxLines: 3,
        autofocus: true,
        decoration: InputDecoration(hintText: s.t('report_reason')),
      ),
      okLabel: s.t('send'),
    );
    if (ok != true) return;
    try {
      await s.api.reportSpotRating(ratingId, c.text.trim());
      if (mounted) toast(context, s.t('report_sent'), kind: ToastKind.done);
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final v = d;
    if (v == null)
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: DairaLoader()),
      );
    final ratings = (v['ratings'] as List?)?.cast<Map>() ?? const [];
    final avg = (v['avg_stars'] is num)
        ? (v['avg_stars'] as num).toDouble()
        : 0.0;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LField(v, 'name'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: s.t('share'),
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showShareSheet(
              context,
              kind: 'spot',
              id: widget.id,
              name: LField(v, 'name'),
            ),
          ),
          Tooltip(
            message: s.t(v['my_fav'] == true ? 'remove_fav' : 'add_fav'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: LikeBurst(
                liked: v['my_fav'] == true,
                size: 54,
                color: kPink,
                onTap: () {
                  if (!busy) _fav();
                },
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _metaLine(context, [v['area'], v['city']]),
                        ),
                        Text(
                          enumLabel('price', v['price_range']),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _starRow(avg, size: 18),
                        const SizedBox(width: 6),
                        _ratingLine(
                          context,
                          v['avg_stars'],
                          v['ratings_count'],
                          s,
                        ),
                      ],
                    ),
                    VenueMapCard(
                      address: mapsAddress(v),
                      lat: double.tryParse('${v['lat'] ?? ''}'),
                      lng: double.tryParse('${v['lng'] ?? ''}'),
                      previewImage: widget.mapPreviewImage,
                    ),
                    if (('${v['address'] ?? ''}').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: AddressRow(
                          address: placeAddress(v),
                          mapsQuery: [
                            mapsAddress(v),
                            '${v['area'] ?? ''}',
                            '${v['city'] ?? ''}',
                          ].where((e) => e.trim().isNotEmpty).join(', '),
                          // في العربي بنضيف المنطقة والمحافظة بعد العنوان. في الإنجليزي العنوان
                          // الإنجليزي لوحده كفاية، والمنطقة والمحافظة ظاهرين فوقه في سطر البيانات.
                          city: gLang == 'ar'
                              ? [
                                      areaName('${v['area'] ?? ''}'),
                                      areaName('${v['city'] ?? ''}'),
                                    ]
                                    .where((e) => e.trim().isNotEmpty)
                                    .where((e) => !placeAddress(v).contains(e))
                                    .join(', ')
                              : '',
                          lat: double.tryParse('${v['lat'] ?? ''}'),
                          lng: double.tryParse('${v['lng'] ?? ''}'),
                        ),
                      ),
                    if (_hoursText(v, s).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule_rounded, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              _hoursText(v, s),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    if (('${v['map_url'] ?? ''}').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            TextButton.icon(
                              onPressed: () async {
                                final u = '${v['map_url']}'.trim();
                                if (u.isEmpty) {
                                  await openInMaps(
                                    context,
                                    address:
                                        [
                                              mapsAddress(v),
                                              '${v['area'] ?? ''}',
                                              '${v['city'] ?? ''}',
                                            ]
                                            .where((e) => e.trim().isNotEmpty)
                                            .join(', '),
                                    lat: double.tryParse('${v['lat'] ?? ''}'),
                                    lng: double.tryParse('${v['lng'] ?? ''}'),
                                  );
                                  return;
                                }
                                try {
                                  final ok = await launchUrl(
                                    Uri.parse(u),
                                    mode: LaunchMode.externalApplication,
                                  );
                                  if (!ok && mounted)
                                    toast(
                                      context,
                                      s.t('cant_open_link'),
                                      kind: ToastKind.error,
                                    );
                                } catch (_) {
                                  if (mounted)
                                    toast(
                                      context,
                                      s.t('cant_open_link'),
                                      kind: ToastKind.error,
                                    );
                                }
                              },
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: Text(s.t('map')),
                            ),
                          ],
                        ),
                      ),
                    if (LField(v, 'description').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          LField(v, 'description'),
                          style: const TextStyle(height: 1.45),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _tag(
                          s.t('f_wifi'),
                          Icons.wifi_rounded,
                          on: v['wifi'] == true,
                        ),
                        _tag(
                          s.t('f_power'),
                          Icons.power_rounded,
                          on: v['power'] == true,
                        ),
                        _noiseTag(v, s),
                      ],
                    ),
                    if (v['offer'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: accentOn(context).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_offer_rounded,
                                size: 16,
                                color: accentOn(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${v['offer']}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: accentOn(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('your_rating'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: busy
                                  ? null
                                  : () => setState(() => picked = i),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  i <= picked
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: const Color(0xFFFFB020),
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: busy ? null : _rate,
                      child: Text(s.t('rate_now')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ratings.isEmpty
                  ? s.t('ratings_title')
                  : '${s.t('ratings_title')} (${ratings.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            if (ratings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  s.t('no_ratings'),
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
              ),
            for (final r in ratings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Avatar(
                      photo: r['photo'],
                      name: '${r['name'] ?? ''}',
                      size: 34,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['name'] ?? ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              _starRow(
                                ((r['stars'] ?? 0) as num).toDouble(),
                                size: 14,
                              ),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                iconSize: 16,
                                icon: const Icon(Icons.flag_outlined),
                                tooltip: s.t('report_rating'),
                                onPressed: () =>
                                    _report((r['id'] as num).toInt()),
                              ),
                            ],
                          ),
                          if (('${r['comment'] ?? ''}').isNotEmpty)
                            Text(
                              '${r['comment']}',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MyFavoriteSpotsScreen extends StatefulWidget {
  const MyFavoriteSpotsScreen({super.key});
  @override
  State<MyFavoriteSpotsScreen> createState() => _MyFavoriteSpotsScreenState();
}

class _MyFavoriteSpotsScreenState extends State<MyFavoriteSpotsScreen> {
  List<Map<String, dynamic>>? list;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myFavoriteSpots();
      if (mounted) setState(() => list = r);
    } catch (e) {
      if (mounted) {
        setState(() => list ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_favs'))),
      body: RefreshIndicator(
        onRefresh: load,
        child: list == null
            ? const Center(child: DairaLoader())
            : list!.isEmpty
            ? ListView(
                children: [
                  SizedBox(
                    height: 380,
                    child: EmptyState(
                      Icons.bookmark_border_rounded,
                      s.t('no_favs'),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: list!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final p = list![i];
                  final av = _avgOf(p['avg_stars']);
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SpotScreen(id: (p['id'] as num).toInt()),
                          ),
                        );
                        load();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: accentOn(context).withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: accentOn(context),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    LField(p, 'name'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '${p['area'] ?? ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        ),
                                      ),
                                      if (av > 0) ...[
                                        _dot(Theme.of(context).hintColor),
                                        Text(
                                          av.toStringAsFixed(1),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 13,
                                          color: Color(0xFFFFB020),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_left_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
