import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'football.dart';
import '../strings.dart';

/// The member side of establishments: approved places by type, with hours,
/// features, contact and the units that can actually be booked.
class PlacesScreen extends StatefulWidget {
  final String? typeKey;
  const PlacesScreen({super.key, this.typeKey});
  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  List<Map<String, dynamic>> types = [];
  List<Map<String, dynamic>> places = [];
  String? type;
  bool busy = true;
  final searchCtl = TextEditingController();
  String q = '';

  /// المكان أو المنطقة اللي المستخدم بيدور عليها.
  List<Map<String, dynamic>> get shown {
    final query = q.trim().toLowerCase();
    if (query.isEmpty) return places;
    return places.where((p) => [
          '${p['name'] ?? ''}',
          '${p['area'] ?? ''}',
          '${p['city'] ?? ''}',
          '${p['type_ar'] ?? ''}',
          '${p['type_en'] ?? ''}',
        ].join(' ').toLowerCase().contains(query)).toList();
  }

  @override
  void initState() {
    super.initState();
    type = widget.typeKey;
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    if (mounted) setState(() => busy = true);
    try {
      final ts = await s.api.estTypes();
      final ps = await s.api.places(type);
      if (!mounted) return;
      setState(() { types = ts; places = ps; busy = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('places'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            controller: searchCtl,
            onChanged: (v) => setState(() => q = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: s.t('place_search_hint'),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () { searchCtl.clear(); setState(() => q = ''); }),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(
                label: Text(s.t('all')),
                selected: type == null,
                onSelected: (_) { setState(() => type = null); load(); })),
              for (final x in types) Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(
                label: Text('${x['label_ar']}'),
                selected: type == '${x['key']}',
                onSelected: (_) { setState(() => type = '${x['key']}'); load(); })),
            ],
          ),
        ),
        if (busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(child: RefreshIndicator(onRefresh: load, child: places.isEmpty
          ? ListView(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 44), child: EmptyState(Icons.storefront_rounded, s.t('no_places')))])
          : shown.isEmpty
          ? ListView(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 44), child: EmptyState(Icons.search_off_rounded, s.t('no_results')))])
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, kTabBarListPad),
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = shown[i];
                return Card(child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlaceScreen(place: p))),
                  child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${p['name']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800))),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: accentOn(context).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                        child: Text('${p['type_ar']}', style: TextStyle(fontSize: 11, color: accentOn(context), fontWeight: FontWeight.w700))),
                    ]),
                    const SizedBox(height: 4),
                    Text('${[p['area'], p['city']].where((e) => '${e ?? ''}'.trim().isNotEmpty).join(T('comma'))}',
                      style: TextStyle(fontSize: 12, color: t.hintColor)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(placeOpenNow(p['hours']) == null ? Icons.schedule_rounded : (placeOpenNow(p['hours'])! ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded),
                        size: 15, color: placeOpenNow(p['hours']) == true ? kSlate : t.hintColor),
                      const SizedBox(width: 5),
                      Text(placeOpenText(p['hours'], s),
                        style: TextStyle(fontSize: 11.5, color: placeOpenNow(p['hours']) == true ? kSlate : t.hintColor)),
                    ]),
                  ])),
                ));
              })),
        ),
      ]),
    );
  }
}

/// One place: the facts the owner entered, plus its bookable units.
class PlaceScreen extends StatefulWidget {
  final Map<String, dynamic> place;
  const PlaceScreen({super.key, required this.place});
  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  List<Map<String, dynamic>>? units;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final all = await s.api.pitches();
      final id = widget.place['id'];
      final mine = all.where((p) => '${p['establishment_id'] ?? ''}' == '$id').toList();
      if (mounted) setState(() => units = mine);
    } catch (_) {
      if (mounted) setState(() => units = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final p = widget.place;
    final features = ((p['features'] ?? []) as List).map((e) => '$e').toList();
    final area = [p['area'], p['city']].where((e) => '${e ?? ''}'.trim().isNotEmpty).join(T('comma'));
    return Scaffold(
      appBar: AppBar(title: Text('${p['name']}')),
      body: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 24), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p['type_ar']}', style: TextStyle(fontSize: 12, color: accentOn(context), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if ('${p['about'] ?? ''}'.trim().isNotEmpty) Text('${p['about']}', style: const TextStyle(fontSize: 13.5, height: 1.5)),
          const SizedBox(height: 10),
          if (area.isNotEmpty) _row(Icons.place_rounded, area),
          if ('${p['address'] ?? ''}'.trim().isNotEmpty) _row(Icons.signpost_rounded, '${p['address']}'),
          if ('${p['phone'] ?? ''}'.trim().isNotEmpty) _row(Icons.call_rounded, '${p['phone']}'),
          _row(placeOpenNow(p['hours']) == true ? Icons.check_circle_rounded : Icons.schedule_rounded, placeOpenText(p['hours'], s)),
          if (features.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(spacing: 6, runSpacing: 6,
            children: features.map((f) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: t.dividerColor.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(20)),
              child: Text(f, style: const TextStyle(fontSize: 11.5)))).toList())),
        ]))),
        const SizedBox(height: 12),
        Text(s.t('place_units'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ..._unitTiles(s, t),
      ]),
    );
  }

  List<Widget> _unitTiles(AppState s, ThemeData t) {
    if (units == null) {
      return const [Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: DairaLoader(size: 44)))];
    }
    if (units!.isEmpty) {
      return [Padding(padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(s.t('no_units'), style: TextStyle(fontSize: 12.5, color: t.hintColor)))];
    }
    return units!.map((u) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: ListTile(
      leading: Icon(Icons.meeting_room_rounded, color: accentOn(context)),
      title: Text('${u['name']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      subtitle: Text('${u['price_per_hour'] ?? ''} ${s.t('${u['unit_kind']}' == 'table' ? 'per_table' : 'per_hour')}', style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_left_rounded, size: 18),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PitchScreen(pitch: u))),
    )))).toList();
  }

  Widget _row(IconData i, String v) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
        Icon(i, size: 15, color: Theme.of(context).hintColor),
        const SizedBox(width: 8),
        Expanded(child: Text(v, style: const TextStyle(fontSize: 12.5))),
      ]));
}

/// true = open now, false = closed now, null = the owner set no hours
bool? placeOpenNow(dynamic hours) {
  if (hours is! Map || hours.isEmpty) return null;
  final now = DateTime.now();
  const keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  final k = keys[now.weekday - 1];
  final d = hours[k];
  if (d is! Map) return false;
  final o = '${d['open'] ?? ''}', c = '${d['close'] ?? ''}';
  if (o.length < 4 || c.length < 4) return null;
  final open = int.tryParse(o.split(':').first), openM = int.tryParse(o.split(':').last);
  final close = int.tryParse(c.split(':').first), closeM = int.tryParse(c.split(':').last);
  if (open == null || close == null) return null;
  final mins = now.hour * 60 + now.minute;
  final from = open * 60 + (openM ?? 0), to = close * 60 + (closeM ?? 0);
  if (to > from) return mins >= from && mins < to;
  return mins >= from || mins < to;
}

String placeOpenText(dynamic hours, AppState s) {
  final o = placeOpenNow(hours);
  if (o == null) return s.t('hours_unknown');
  return o ? s.t('open_now') : s.t('closed_now');
}
