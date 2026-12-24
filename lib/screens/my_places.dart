import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';
import 'notifications.dart';
import '../strings.dart';
import '../ink_switch.dart';
import '../location_picker.dart';
import '../venue_map_card.dart';
import '../glass_theme.dart';

/// تاريخ قصير: 11/12
String _dmy(dynamic d) {
  final v = DateTime.tryParse('${d ?? ''}');
  return v == null ? '' : '${v.day}/${v.month}';
}

IconData _unitIcon(dynamic kind) => kind == 'table'
    ? Icons.table_restaurant_rounded
    : kind == 'hall'
    ? Icons.meeting_room_rounded
    : kind == 'room'
    ? Icons.chair_alt_rounded
    : Icons.sports_soccer_rounded;

Color _statusColor(String st) => st == 'confirmed'
    ? kMint
    : st == 'cancelled'
    ? kPink
    : st == 'completed'
    ? kPrimary
    : kAmber;

/// إضافة وحدة جديدة للمكان. بتستخدمها شاشة المكان وشاشة صاحب المكان.
Future<bool> promptNewUnit(
  BuildContext context,
  Map<String, dynamic> place,
) async {
  final s = context.read<AppState>();
  final res = await showGlassDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => const NewUnitDialog(),
  );
  if (res == null) return false;
  try {
    await s.api.saveUnit({
      'establishment_id': place['id'],
      'name': res['name'],
      'unit_kind': res['kind'],
      'price_per_hour': res['price'],
      'city': place['city'] ?? '',
      'area': place['area'] ?? '',
    });
    return true;
  } catch (e) {
    if (context.mounted) toast(context, s.err(e), kind: ToastKind.error);
    return false;
  }
}

/// ديالوج إضافة منشأة جديدة: الاسم، السعر، ونوعها (نادي أو كافيه).
class NewUnitDialog extends StatefulWidget {
  const NewUnitDialog({super.key});
  @override
  State<NewUnitDialog> createState() => _NewUnitDialogState();
}

class _NewUnitDialogState extends State<NewUnitDialog> {
  final n = TextEditingController();
  final pr = TextEditingController();
  String kind = 'pitch';
  bool badPrice = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 48),
      backgroundColor: cardColorOf(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(s.t('unit_new')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                s.t('unit_kind_field'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: t.hintColor,
                ),
              ),
            ),
            for (final k in const ['pitch', 'table'])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => kind = k),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: kind == k
                          ? accentOn(context).withValues(alpha: .12)
                          : Colors.transparent,
                      border: Border.all(
                        color: kind == k ? kPrimary : t.dividerColor,
                        width: kind == k ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          kind == k
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 20,
                          color: kind == k ? kPrimary : t.hintColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.t('unit_$k'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: kind == k
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          _unitIcon(k),
                          size: 18,
                          color: kind == k ? kPrimary : t.hintColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            TextField(
              controller: n,
              decoration: InputDecoration(labelText: s.t('unit_name')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pr,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.t(
                  kind == 'table' ? 'price_table_field' : 'unit_price',
                ),
                errorText: badPrice ? s.t('price_required') : null,
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        SizedBox(
          width: double.infinity,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.t('cancel')),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      final v = int.tryParse(pr.text.trim()) ?? 0;
                      if (v <= 0) {
                        setState(() => badPrice = true);
                        return;
                      }
                      Navigator.pop(context, {
                        'name': n.text.trim(),
                        'price': pr.text.trim(),
                        'kind': kind,
                      });
                    },
                    child: Text(s.t('save')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The owner side: my places, their review state, and the units each one books.
class MyPlacesScreen extends StatefulWidget {
  const MyPlacesScreen({super.key});
  @override
  State<MyPlacesScreen> createState() => _MyPlacesScreenState();
}

class _MyPlacesScreenState extends State<MyPlacesScreen> {
  List<Map<String, dynamic>>? places;
  List<Map<String, dynamic>> types = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final t = await s.api.estTypes();
      final p = await s.api.myPlaces();
      if (!mounted) return;
      setState(() {
        types = t;
        places = p;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => places ??= []);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _open([Map<String, dynamic>? place]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceFormScreen(place: place, types: types),
      ),
    );
    if (changed == true) load();
  }

  Future<void> _openOwner(Map<String, dynamic> place) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OwnerPlaceScreen(place: place)),
    );
    load();
  }

  Future<void> _deletePlace(Map<String, dynamic> p) async {
    final s = context.read<AppState>();
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (_) => DeletePlaceDialog(name: '${p['name'] ?? ''}'),
    );
    if (ok != true) return;
    try {
      await s.api.deletePlace((p['id'] as num).toInt());
      if (!mounted) return;
      toast(context, s.t('place_deleted'), kind: ToastKind.done);
      load();
    } catch (e) {
      if (!mounted) return;
      if ('$e'.contains('has_bookings')) {
        var n = 0;
        try {
          n = await s.api.placeBlockingBookings((p['id'] as num).toInt());
        } catch (_) {}
        if (!mounted) return;
        toast(
          context,
          n > 0
              ? TP(n == 1 ? 'place_blocked_one' : 'place_blocked_n', {
                  'n': '$n',
                })
              : s.t('place_has_bookings'),
          kind: ToastKind.error,
        );
        return;
      }
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_places'))),
      floatingActionButton: GlassPillButton(
        onTap: types.isEmpty ? null : () => _open(),
        icon: Icons.add_business_rounded,
        label: s.t('place_new'),
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: places == null
            ? const Center(child: DairaLoader())
            : places!.isEmpty
            ? ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      Icons.storefront_rounded,
                      s.t('no_my_places'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      s.t('place_intro'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.6,
                        color: t.hintColor,
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                itemCount: places!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final p = places![i];
                  return PlaceCard(
                    place: p,
                    onOpen: () => _openOwner(p),
                    onEdit: () => _open(p),
                    onDelete: () => _deletePlace(p),
                  );
                },
              ),
      ),
    );
  }
}

/// شاشة صاحب المكان: بتجيب بيانات المكان ووحداته وعدد الطلبات المستنية.
class OwnerPlaceScreen extends StatefulWidget {
  final Map<String, dynamic> place;
  const OwnerPlaceScreen({super.key, required this.place});
  @override
  State<OwnerPlaceScreen> createState() => _OwnerPlaceScreenState();
}

class _OwnerPlaceScreenState extends State<OwnerPlaceScreen> {
  late Map<String, dynamic> place = widget.place;
  List<Map<String, dynamic>>? units;
  int waiting = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final all = await s.api.estUnits();
      final mine = all
          .where((u) => '${u['establishment_id']}' == '${place['id']}')
          .toList();
      var w = 0;
      try {
        final b = await s.api.ownerBookings(est: (place['id'] as num).toInt());
        w = b.where((x) => '${x['status']}' == 'pending').length;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        units = mine;
        waiting = w;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => units ??= []);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _refreshPlace() async {
    final s = context.read<AppState>();
    try {
      final all = await s.api.myPlaces();
      final fresh = all.where((x) => '${x['id']}' == '${place['id']}').toList();
      if (mounted && fresh.isNotEmpty) setState(() => place = fresh.first);
    } catch (_) {}
  }

  Future<void> _edit() async {
    final s = context.read<AppState>();
    List<Map<String, dynamic>> types = [];
    try {
      types = await s.api.estTypes();
    } catch (_) {}
    if (!mounted) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceFormScreen(place: place, types: types),
      ),
    );
    if (changed == true) {
      await _refreshPlace();
      load();
    }
  }

  Future<void> _addUnit() async {
    if (await promptNewUnit(context, place)) load();
  }

  Future<void> _openUnit(Map<String, dynamic> u) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerSlotsScreen(unit: u, place: place),
      ),
    );
    load();
  }

  Future<void> _openRequests() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OwnerRequestsScreen(place: place)),
    );
    load();
  }

  Future<void> _deleteUnit(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (_) => DeleteUnitDialog(name: '${u['name'] ?? ''}'),
    );
    if (ok != true) return;
    try {
      await s.api.deleteUnit((u['id'] as num).toInt());
      if (!mounted) return;
      toast(context, s.t('unit_deleted'), kind: ToastKind.done);
      load();
    } catch (e) {
      if (!mounted) return;
      toast(
        context,
        '$e'.contains('has_bookings') ? s.t('unit_has_bookings') : s.err(e),
        kind: ToastKind.error,
      );
    }
  }

  Future<void> _weekUnit(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (_) => WeekSlotsDialog(table: '${u['unit_kind']}' == 'table'),
    );
    if (ok != true) return;
    try {
      final r = await s.api.slotsWeek((u['id'] as num).toInt());
      if (!mounted) return;
      final n = (r['inserted'] as num?)?.toInt() ?? 0;
      toast(
        context,
        n > 0 ? TP('slots_week_done', {'n': n}) : s.t('slots_week_already'),
        kind: ToastKind.error,
      );
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => OwnerPlaceView(
    place: place,
    units: units,
    waiting: waiting,
    onDeleteUnit: _deleteUnit,
    onWeekUnit: _weekUnit,
    onEdit: _edit,
    onAddUnit: _addUnit,
    onOpenUnit: _openUnit,
    onOpenRequests: _openRequests,
  );
}

/// شكل شاشة المكان. البيانات جاية من بره عشان تنعرض في الاختبارات كمان.
class OwnerPlaceView extends StatelessWidget {
  final Map<String, dynamic> place;
  final List<Map<String, dynamic>>? units;
  final int waiting;
  final VoidCallback onEdit;
  final VoidCallback onAddUnit;
  final ValueChanged<Map<String, dynamic>> onOpenUnit;
  final VoidCallback onOpenRequests;
  final ValueChanged<Map<String, dynamic>> onDeleteUnit;
  final ValueChanged<Map<String, dynamic>> onWeekUnit;
  const OwnerPlaceView({
    super.key,
    required this.place,
    required this.units,
    required this.waiting,
    required this.onEdit,
    required this.onAddUnit,
    required this.onOpenUnit,
    required this.onOpenRequests,
    required this.onDeleteUnit,
    required this.onWeekUnit,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final st = '${place['status']}';
    final color = st == 'approved'
        ? kMint
        : st == 'rejected'
        ? kPink
        : kAmber;
    final approved = st == 'approved';
    final phone = '${place['phone'] ?? ''}'.trim();
    final payNumber = '${place['pay_number'] ?? ''}'.trim();
    final payMethod = '${place['pay_method'] ?? ''}'.trim();
    final depFix = (place['deposit_fixed'] as num?)?.toInt();
    final depPct = (place['deposit_percent'] as num?)?.toInt();
    final depositText = depFix != null && depFix > 0
        ? TP('egp_n', {'n': depFix})
        : depPct != null && depPct > 0
        ? '$depPct٪'
        : s.t('no_deposit_place');
    final where = [
      place['area'],
      place['city'],
    ].where((e) => '${e ?? ''}'.trim().isNotEmpty).join(T('comma'));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${place['name']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: s.t('place_edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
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
                        child: Text(
                          '${place['type_ar'] ?? ''}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: t.hintColor,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          s.t('est_$st'),
                          style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (where.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        where,
                        style: TextStyle(fontSize: 12.5, color: t.hintColor),
                      ),
                    ),
                  if (phone.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: phone));
                            toast(context, s.t('copied'), kind: ToastKind.done);
                          },
                          icon: const Icon(Icons.phone_outlined, size: 18),
                          label: Text(phone, textDirection: TextDirection.ltr),
                        ),
                      ),
                    ),
                  if ('${place['review_note'] ?? ''}'.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${place['review_note']}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: kPink,
                          height: 1.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('owner_pay_title'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      payNumber.isEmpty ? s.t('no_pay_number') : payNumber,
                      textDirection: payNumber.isEmpty
                          ? null
                          : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: payNumber.isEmpty
                            ? FontWeight.w500
                            : FontWeight.w800,
                        color: payNumber.isEmpty ? t.hintColor : kMint,
                      ),
                    ),
                    if (payMethod.isNotEmpty)
                      Text(
                        payMethod,
                        style: TextStyle(fontSize: 12, color: t.hintColor),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      '${s.t('deposit_word')}: $depositText',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: depositText == s.t('no_deposit_place')
                            ? t.hintColor
                            : kCream,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('units_title'),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onAddUnit,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(s.t('unit_new_one')),
              ),
            ],
          ),
          if (!approved)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: kPink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: kPink,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t('place_pending_note'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: kPink,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (units == null)
            const Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: DairaLoader(size: 44)),
            )
          else if (units!.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                s.t('owner_place_hint'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: t.hintColor,
                  height: 1.6,
                ),
              ),
            )
          else
            for (final u in units!) _unitCard(context, s, u),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              leading: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accentOn(context).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.event_note_rounded,
                  color: accentOn(context),
                  size: 20,
                ),
              ),
              title: Text(
                s.t('owner_requests'),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                waiting > 0
                    ? TP('owner_requests_waiting', {'n': waiting})
                    : s.t('no_requests'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: waiting > 0 ? FontWeight.w700 : FontWeight.w500,
                  color: waiting > 0 ? kAmber : t.hintColor,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: onOpenRequests,
            ),
          ),
        ],
      ),
    );
  }

  Widget _unitCard(BuildContext context, AppState s, Map<String, dynamic> u) {
    final t = Theme.of(context);
    final kind = '${u['unit_kind'] ?? 'pitch'}';
    final price = (u['price_per_hour'] as num?)?.toInt();
    final slots = (u['slots'] as num?)?.toInt() ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onOpenUnit(u),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: accentOn(context).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _unitIcon(kind),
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
                          '${u['name']}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (hasKey(s.lang, 'unit_$kind')) s.t('unit_$kind'),
                            if (price != null)
                              '${TP('egp_n', {'n': price})} ${s.t(kind == 'table' ? 'per_table' : 'per_hour')}',
                            TP('units_slots_n', {'n': slots}),
                          ].join(' · '),
                          style: TextStyle(fontSize: 12, color: t.hintColor),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: t.hintColor),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: OutlinedButton.icon(
                          onPressed: () => onWeekUnit(u),
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 17,
                          ),
                          label: Text(
                            s.t('slots_week_btn'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 38,
                      child: TextButton.icon(
                        onPressed: () => onDeleteUnit(u),
                        style: TextButton.styleFrom(
                          foregroundColor: kDanger,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                        ),
                        label: Text(
                          s.t('delete_word'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مواعيد وحدة واحدة.
class OwnerSlotsScreen extends StatefulWidget {
  final Map<String, dynamic> unit;
  final Map<String, dynamic> place;
  const OwnerSlotsScreen({super.key, required this.unit, required this.place});
  @override
  State<OwnerSlotsScreen> createState() => _OwnerSlotsScreenState();
}

class _OwnerSlotsScreenState extends State<OwnerSlotsScreen> {
  List<Map<String, dynamic>>? slots;
  int day = DateTime.now().weekday;

  int get unitId => (widget.unit['id'] as num).toInt();
  int get unitPrice => (widget.unit['price_per_hour'] as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.ownerSlots(unitId);
      if (mounted) setState(() => slots = r);
    } catch (e) {
      if (!mounted) return;
      setState(() => slots ??= []);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _save(Map<String, dynamic> body) async {
    final s = context.read<AppState>();
    try {
      await s.api.ownerSlotSave(body);
      if (mounted) {
        toast(context, s.t('slot_saved'), kind: ToastKind.done);
        load();
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _toggle(Map<String, dynamic> sl, bool on) => _save({
    'id': (sl['id'] as num).toInt(),
    'pitch_id': unitId,
    'minutes': (sl['minutes'] as num?)?.toInt() ?? 60,
    'active': on,
  });

  Future<void> _edit([Map<String, dynamic>? slot, int? forDay]) async {
    final s = context.read<AppState>();
    var day =
        (slot?['weekday'] as num?)?.toInt() ?? forDay ?? DateTime.now().weekday;
    var minutes = (slot?['minutes'] as num?)?.toInt() ?? 60;
    var active = slot?['active'] != false;
    final raw = '${slot?['start_time'] ?? '18:00'}';
    var timeText = raw.length >= 5 ? raw.substring(0, 5) : raw;
    final price = TextEditingController(
      text: slot?['price_per_hour'] == null ? '' : '${slot!['price_per_hour']}',
    );
    final res = await showGlassDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 32,
          ),
          contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          title: Text(
            s.t(slot == null ? 'slot_new' : 'slot_edit'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  value: day,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: s.t('slot_day'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                  ),
                  items: [
                    for (var i = 1; i <= 7; i++)
                      DropdownMenuItem(value: i, child: Text(s.t('d$i'))),
                  ],
                  onChanged: (v) => setD(() => day = v ?? day),
                ),
                const SizedBox(height: 14),
                Time12Field(
                  label: s.t('slot_time'),
                  value: timeText,
                  onChanged: (v) => setD(() => timeText = v),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: minutes,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: s.t('slot_minutes'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                  ),
                  items: [
                    for (final m in [30, 45, 60, 90, 120, 150, 180])
                      DropdownMenuItem(
                        value: m,
                        child: Text('$m ${s.t('minutes')}'),
                      ),
                  ],
                  onChanged: (v) => setD(() => minutes = v ?? minutes),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    labelText: s.t('slot_price'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    hintText: TP('egp_n', {'n': unitPrice}),
                    helperText: s.t('slot_price_hint'),
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t(active ? 'slot_on' : 'slot_off'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    InkSwitch(
                      scale: kInkSwitchRowScale,
                      value: active,
                      onChanged: (v) => setD(() => active = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          actions: [
            if (slot != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(c, 'delete'),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(
                      s.t('slot_delete'),
                      style: const TextStyle(
                        color: kPink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(c, 'cancel'),
                      child: Text(
                        s.t('cancel'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(c, 'save'),
                      child: Text(
                        s.t('save'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (res == null || res == 'cancel') return;
    final id = (slot?['id'] as num?)?.toInt();
    if (res == 'delete') {
      if (id == null || !mounted) return;
      if (!await confirmDialog(
        context,
        s,
        s.t('slot_delete_q'),
        okLabel: s.t('delete_word'),
        danger: true,
      ))
        return;
      try {
        await s.api.ownerSlotSave({'id': id, 'delete': true});
        if (mounted) {
          toast(context, s.t('slot_deleted'), kind: ToastKind.done);
          load();
        }
      } catch (e) {
        if (mounted) toast(context, s.err(e), kind: ToastKind.error);
      }
      return;
    }
    final tv = timeText.trim();
    if (!RegExp(r'^\d{1,2}:\d{2}$').hasMatch(tv)) {
      if (mounted) toast(context, s.t('slot_time_hint'));
      return;
    }
    await _save({
      'id': id,
      'pitch_id': unitId,
      'weekday': day,
      'start_time': tv.padLeft(5, '0'),
      'minutes': minutes,
      'active': active,
      'price_per_hour': price.text.trim(),
    });
  }

  Future<void> _week() async {
    final s = context.read<AppState>();
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (_) =>
          WeekSlotsDialog(table: '${widget.unit['unit_kind']}' == 'table'),
    );
    if (ok != true) return;
    try {
      final r = await s.api.slotsWeek(unitId);
      if (!mounted) return;
      final n = (r['inserted'] as num?)?.toInt() ?? 0;
      toast(
        context,
        n > 0 ? TP('slots_week_done', {'n': n}) : s.t('slots_week_already'),
        kind: ToastKind.error,
      );
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => OwnerSlotsView(
    unit: widget.unit,
    slots: slots,
    day: day,
    onDay: (d) => setState(() => day = d),
    onEdit: _edit,
    onToggle: _toggle,
    onNew: (d) => _edit(null, d),
    onWeek: _week,
  );
}

/// شكل شاشة المواعيد.
class OwnerSlotsView extends StatelessWidget {
  final Map<String, dynamic> unit;
  final List<Map<String, dynamic>>? slots;
  final ValueChanged<Map<String, dynamic>> onEdit;
  final void Function(Map<String, dynamic>, bool) onToggle;
  final ValueChanged<int> onNew;
  final Future<void> Function() onWeek;
  final int day;
  final ValueChanged<int> onDay;
  const OwnerSlotsView({
    super.key,
    required this.unit,
    required this.slots,
    required this.onEdit,
    required this.onToggle,
    required this.onNew,
    required this.onWeek,
    required this.day,
    required this.onDay,
  });

  int get unitPrice => (unit['price_per_hour'] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final grouped = <int, List<Map<String, dynamic>>>{};
    for (final sl in slots ?? const <Map<String, dynamic>>[]) {
      grouped
          .putIfAbsent((sl['weekday'] as num?)?.toInt() ?? 1, () => [])
          .add(sl);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${unit['name']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      floatingActionButton: GlassPillButton(
        onTap: () => onNew(day),
        icon: Icons.add_alarm_rounded,
        label: s.t('slot_new'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
            child: SizedBox(
              height: 44,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => onWeek(),
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: Text(
                  s.t('slots_week_btn'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          if (slots != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
              child: _dayStrip(context, s, grouped),
            ),
          Expanded(
            child: slots == null
                ? const Center(child: DairaLoader())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                    children: [
                      if ((grouped[day] ?? const <Map<String, dynamic>>[])
                          .isEmpty) ...[
                        const SizedBox(height: 30),
                        EmptyState(Icons.schedule_rounded, s.t('no_slots')),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            s.t('slot_tap_hint'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.6,
                              color: t.hintColor,
                            ),
                          ),
                        ),
                      ] else ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                          child: Text(
                            s.t('d$day'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: accentOn(context),
                            ),
                          ),
                        ),
                        for (final sl in grouped[day]!)
                          _slotRow(context, s, sl),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 16, 6, 0),
                          child: Text(
                            s.t('slot_tap_hint'),
                            style: TextStyle(
                              fontSize: 12,
                              color: t.hintColor,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// شريط الأيام: السبت للأحد، وفيه تاريخ كل يوم وعدد مواعيده.
  Widget _dayStrip(
    BuildContext context,
    AppState s,
    Map<int, List<Map<String, dynamic>>> grouped,
  ) {
    final t = Theme.of(context);
    final today = DateTime.now();
    return Row(
      children: [
        for (final wd in const <int>[6, 7, 1, 2, 3, 4, 5])
          Expanded(
            child: Builder(
              builder: (context) {
                final d = today.add(Duration(days: (wd - today.weekday) % 7));
                final on = wd == day, isToday = wd == today.weekday;
                final n =
                    (grouped[wd] ?? const <Map<String, dynamic>>[]).length;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onDay(wd),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: on ? kPrimary : t.cardTheme.color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: on
                              ? kPrimary
                              : (isToday
                                    ? accentOn(context).withValues(alpha: .6)
                                    : t.dividerColor),
                          width: isToday && !on ? 1.4 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.t('d$wd'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: on ? Colors.white : t.hintColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${d.day}/${d.month}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: on ? Colors.white : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isToday
                                ? s.t('today')
                                : TP('units_slots_n', {'n': n}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              color: on ? Colors.white70 : t.hintColor,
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
      ],
    );
  }

  Widget _slotRow(BuildContext context, AppState s, Map<String, dynamic> sl) {
    final t = Theme.of(context);
    final on = sl['active'] != false;
    final price = (sl['price_per_hour'] as num?)?.toInt();
    final booked = (sl['booked_count'] as num?)?.toInt() ?? 0;
    final next = sl['booked_next'];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onEdit(sl),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(
            children: [
              Text(
                clock12(sl['start_time']),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: on ? null : t.hintColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sl['minutes']} ${s.t('minutes')}',
                      style: TextStyle(fontSize: 12, color: t.hintColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      price == null
                          ? '${s.t('slot_price_unit')} · ${TP('egp_n', {'n': unitPrice})}'
                          : TP('egp_n', {'n': price}),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: price == null
                            ? FontWeight.w500
                            : FontWeight.w800,
                        color: price == null ? t.hintColor : kMint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (on
                                        ? (booked > 0 ? kPink : kMint)
                                        : t.hintColor)
                                    .withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            !on
                                ? s.t('slot_closed')
                                : booked > 0
                                ? (next == null
                                      ? s.t('slot_booked')
                                      : '${s.t('slot_booked')} $next')
                                : s.t('slot_free'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: on
                                  ? (booked > 0 ? kPink : kMint)
                                  : t.hintColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              InkSwitch(
                scale: kInkSwitchRowScale,
                value: on,
                onChanged: (v) => onToggle(sl, v),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// طلبات الحجز اللي وصلت للمكان.
class OwnerRequestsScreen extends StatefulWidget {
  final Map<String, dynamic> place;
  const OwnerRequestsScreen({super.key, required this.place});
  @override
  State<OwnerRequestsScreen> createState() => _OwnerRequestsScreenState();
}

class _OwnerRequestsScreenState extends State<OwnerRequestsScreen> {
  List<Map<String, dynamic>>? list;
  String filter = 'all';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.ownerBookings(
        est: (widget.place['id'] as num).toInt(),
      );
      if (mounted) setState(() => list = r);
    } catch (e) {
      if (!mounted) return;
      setState(() => list ??= []);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _set(
    Map<String, dynamic> b,
    String status, [
    String reason = '',
  ]) async {
    final s = context.read<AppState>();
    try {
      await s.api.ownerSetBookingStatus(
        (b['id'] as num).toInt(),
        status,
        reason,
      );
      if (mounted) {
        toast(
          context,
          s.t(status == 'confirmed' ? 'req_confirmed' : 'req_rejected'),
          kind: ToastKind.done,
        );
        load();
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// فتح شات خاص مع الطرف التاني بخصوص الحجز.
  Future<void> _contact(Map<String, dynamic> b) async {
    final s = context.read<AppState>();
    try {
      final c = await s.api.bookingContact((b['id'] as num).toInt());
      final other = '${c['other_id'] ?? ''}';
      if (other.isEmpty || c['is_self'] == true) {
        toast(context, s.t('contact_self'), kind: ToastKind.error);
        return;
      }
      final conv = await s.api.startDm(other);
      if (!mounted) return;
      final line = TP('booking_chat_line', {
        'day': _dmy(b['play_date']),
        'time': clock12(b['starts_at']),
        'place': '${b['pitch'] ?? ''}',
      });
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            conv: {
              'id': conv,
              'other_id': other,
              'name': '${c['other_name'] ?? ''}',
            },
            draft: line,
          ),
        ),
      );
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// ورقة تأكيد: بتوريه اللي بيتأكد منه قبل ما يدوس.
  Future<void> _ask(Map<String, dynamic> b, String status) async {
    final s = context.read<AppState>();
    final reason = TextEditingController();
    final deposit = (b['deposit'] as num?)?.toInt();
    final total = (b['total'] as num?)?.toInt() ?? 0;
    final ok = await showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: StatefulBuilder(
          builder: (c, setD) {
            Widget row(String k, String v) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      k,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(c).hintColor,
                      ),
                    ),
                  ),
                  Text(
                    v,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t(
                      status == 'confirmed'
                          ? 'req_confirm_title'
                          : 'req_reject_title',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  row(s.t('req_member'), '${b['user_name'] ?? ''}'),
                  row(s.t('req_day'), _dmy(b['play_date'])),
                  row(s.t('req_time'), clock12(b['starts_at'])),
                  row(s.t('req_duration'), '${b['minutes']} ${s.t('minutes')}'),
                  row(s.t('req_price'), TP('egp_n', {'n': total})),
                  row(
                    s.t('req_deposit'),
                    deposit == null
                        ? s.t('no_deposit_place')
                        : TP('egp_n', {'n': deposit}),
                  ),
                  if (status == 'cancelled') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: reason,
                      decoration: InputDecoration(
                        labelText: s.t('req_reason_hint'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: Text(
                              s.t('cancel'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            style: status == 'cancelled'
                                ? FilledButton.styleFrom(
                                    backgroundColor: kDanger,
                                  )
                                : null,
                            onPressed: () => Navigator.pop(c, true),
                            child: Text(
                              s.t(
                                status == 'confirmed'
                                    ? 'req_confirm'
                                    : 'req_reject',
                              ),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    if (ok == true) await _set(b, status, reason.text.trim());
  }

  @override
  Widget build(BuildContext context) => OwnerRequestsView(
    place: widget.place,
    list: list,
    filter: filter,
    onFilter: (f) => setState(() => filter = f),
    onAsk: _ask,
    onContact: _contact,
  );
}

/// شكل شاشة الطلبات.
class OwnerRequestsView extends StatelessWidget {
  final Map<String, dynamic> place;
  final List<Map<String, dynamic>>? list;
  final String filter;
  final ValueChanged<String> onFilter;
  final void Function(Map<String, dynamic>, String) onAsk;
  final ValueChanged<Map<String, dynamic>> onContact;
  const OwnerRequestsView({
    super.key,
    required this.place,
    required this.list,
    required this.filter,
    required this.onFilter,
    required this.onAsk,
    required this.onContact,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final rows = (list ?? const <Map<String, dynamic>>[])
        .where((b) => filter == 'all' || '${b['status']}' == filter)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('owner_requests')),
        actions: const [NotifBell()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              children: [
                for (final f in ['all', 'pending', 'confirmed', 'cancelled'])
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(f == 'all' ? s.t('all') : s.t('b_$f')),
                      selected: filter == f,
                      onSelected: (_) => onFilter(f),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: list == null
          ? const Center(child: DairaLoader())
          : rows.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 40),
                EmptyState(Icons.event_note_rounded, s.t('no_requests')),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    '${place['name']}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: t.hintColor),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final b = rows[i];
                final st = '${b['status']}';
                final pending = st == 'pending';
                final phone = '${b['user_phone'] ?? ''}'.trim();
                final total = (b['total'] as num?)?.toInt() ?? 0;
                final deposit = (b['deposit'] as num?)?.toInt();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b['pitch'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _statusColor(st).withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                s.t('b_$st'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: _statusColor(st),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_dmy(b['play_date'])} · ${clock12(b['starts_at'])} · ${b['minutes']} ${s.t('minutes')}',
                          style: TextStyle(fontSize: 12.5, color: t.hintColor),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b['user_name'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (phone.isNotEmpty)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: phone));
                                  toast(
                                    context,
                                    s.t('copied'),
                                    kind: ToastKind.done,
                                  );
                                },
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  phone,
                                  textDirection: TextDirection.ltr,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${TP('req_players_n', {'n': b['players']})} · ${s.t('vis_${b['visibility']}')}',
                          style: TextStyle(fontSize: 12.5, color: t.hintColor),
                        ),
                        if ('${b['note'] ?? ''}'.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${b['note']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: t.hintColor,
                                height: 1.5,
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          '${s.t('req_total')} ${TP('egp_n', {'n': total})}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: accentOn(context),
                          ),
                        ),
                        Text(
                          '${s.t('req_deposit')}: ${deposit == null ? s.t('no_deposit_place') : TP('egp_n', {'n': deposit})}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: t.hintColor,
                          ),
                        ),
                        if ('${b['owner_note'] ?? ''}'.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${b['owner_note']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: kDanger,
                                height: 1.5,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: SizedBox(
                            width: double.infinity,
                            height: 42,
                            child: OutlinedButton.icon(
                              onPressed: () => onContact(b),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 17,
                              ),
                              label: Text(
                                s.t('contact'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if ('${b['status']}' == 'confirmed')
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: SizedBox(
                              width: double.infinity,
                              height: 42,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: kDanger,
                                  side: BorderSide(
                                    color: kDanger.withValues(alpha: .55),
                                  ),
                                ),
                                onPressed: () => onAsk(b, 'cancelled'),
                                child: Text(
                                  s.t('cancel_booking'),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (pending)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 44,
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: kDanger,
                                        side: const BorderSide(color: kDanger),
                                      ),
                                      onPressed: () => onAsk(b, 'cancelled'),
                                      child: Text(
                                        s.t('req_reject'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 44,
                                    child: FilledButton(
                                      onPressed: () => onAsk(b, 'confirmed'),
                                      child: Text(
                                        s.t('req_confirm'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Add or edit one place, and manage the units it books.
class PlaceFormScreen extends StatefulWidget {
  final Map<String, dynamic>? place;
  final List<Map<String, dynamic>> types;
  const PlaceFormScreen({super.key, this.place, required this.types});
  @override
  State<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends State<PlaceFormScreen> {
  late final Map<String, dynamic> p = widget.place ?? {};
  late final name = TextEditingController(text: '${p['name'] ?? ''}');
  late final about = TextEditingController(text: '${p['about'] ?? ''}');
  late final area = TextEditingController(text: '${p['area'] ?? ''}');
  late final city = TextEditingController(text: '${p['city'] ?? ''}');
  late final address = TextEditingController(text: '${p['address'] ?? ''}');
  late double? lat = (p['lat'] as num?)?.toDouble();
  late double? lng = (p['lng'] as num?)?.toDouble();
  late final phone = TextEditingController(text: '${p['phone'] ?? ''}');
  late final features = TextEditingController(
    text: ((p['features'] ?? []) as List).join(T('comma')),
  );
  late final openAt = TextEditingController(text: _firstHour('open'));
  late final closeAt = TextEditingController(text: _firstHour('close'));
  late final payNumber = TextEditingController(
    text: '${p['pay_number'] ?? ''}',
  );
  late final payMethod = TextEditingController(
    text: '${p['pay_method'] ?? ''}',
  );
  late final depFixed = TextEditingController(
    text: p['deposit_fixed'] == null ? '' : '${p['deposit_fixed']}',
  );
  late final depPct = TextEditingController(
    text: p['deposit_percent'] == null ? '' : '${p['deposit_percent']}',
  );
  int? typeId;
  bool busy = false;
  List<Map<String, dynamic>>? units;

  String _firstHour(String k) {
    final h = p['hours'];
    if (h is Map) {
      for (final d in h.values) {
        if (d is Map && '${d[k] ?? ''}'.isNotEmpty) return '${d[k]}';
      }
    }
    return k == 'open' ? '10:00' : '23:00';
  }

  @override
  void initState() {
    super.initState();
    typeId =
        (p['type_id'] as num?)?.toInt() ??
        (widget.types.isNotEmpty
            ? (widget.types.first['id'] as num).toInt()
            : null);
    if (p['id'] != null) loadUnits();
  }

  Future<void> loadUnits() async {
    final s = context.read<AppState>();
    try {
      final all = await s.api.estUnits();
      if (mounted)
        setState(
          () => units = all
              .where((u) => '${u['establishment_id']}' == '${p['id']}')
              .toList(),
        );
    } catch (_) {
      if (mounted) setState(() => units = []);
    }
  }

  Future<void> save() async {
    final s = context.read<AppState>();
    if (name.text.trim().isEmpty) {
      toast(context, s.t('place_name_required'), kind: ToastKind.error);
      return;
    }
    setState(() => busy = true);
    final days = ['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri'];
    final hours = <String, dynamic>{};
    for (final d in days) {
      hours[d] = {'open': openAt.text.trim(), 'close': closeAt.text.trim()};
    }
    try {
      final res = await s.api.savePlace({
        'id': p['id'],
        'type_id': typeId,
        'name': name.text.trim(),
        'about': about.text.trim(),
        'area': area.text.trim(),
        'city': city.text.trim(),
        'address': address.text.trim(),
        'lat': lat,
        'lng': lng,
        'phone': phone.text.trim(),
        'hours': hours,
        'features': features.text
            .split(RegExp(r'[،,]'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      });
      int? id = res is Map ? (res['id'] as num?)?.toInt() : null;
      id ??= (p['id'] as num?)?.toInt();
      if (id != null) {
        try {
          await s.api.savePlacePay(id, {
            'pay_number': payNumber.text.trim(),
            'pay_method': payMethod.text.trim(),
            'deposit_fixed': depFixed.text.trim(),
            'deposit_percent': depPct.text.trim(),
          });
        } catch (e) {
          if (!mounted) return;
          setState(() => busy = false);
          toast(context, s.err(e), kind: ToastKind.error);
          return;
        }
      }
      if (!mounted) return;
      toast(context, s.t('place_saved'), kind: ToastKind.done);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> addUnit() async {
    if (await promptNewUnit(context, p)) loadUnits();
  }

  /// بيفتح الخريطة، واللي يترجع منها بيكتب العنوان ويحفظ الإحداثيات معاه.
  Future<void> _pickLocation() async {
    final has = lat != null && lng != null;
    final r = await Navigator.push<PickedPlace>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initial: has
              ? PickedPlace(lat: lat!, lng: lng!, address: address.text.trim())
              : null,
        ),
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      if (r.address.trim().isNotEmpty) address.text = r.address.trim();
      lat = r.lat;
      lng = r.lng;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final approved = '${p['status']}' == 'approved';
    return Scaffold(
      appBar: AppBar(
        title: Text(p['id'] == null ? s.t('place_new') : s.t('place_edit')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(labelText: s.t('place_name')),
          ),
          const SizedBox(height: 10),
          Text(
            s.t('place_type'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.hintColor,
            ),
          ),
          const SizedBox(height: 8),
          for (final x in widget.types)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => typeId = (x['id'] as num).toInt()),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: typeId == (x['id'] as num).toInt()
                        ? accentOn(context).withValues(alpha: .12)
                        : Colors.transparent,
                    border: Border.all(
                      color: typeId == (x['id'] as num).toInt()
                          ? kPrimary
                          : t.dividerColor,
                      width: typeId == (x['id'] as num).toInt() ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        typeId == (x['id'] as num).toInt()
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        size: 20,
                        color: typeId == (x['id'] as num).toInt()
                            ? kPrimary
                            : t.hintColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${x['label_ar']}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: typeId == (x['id'] as num).toInt()
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: about,
            maxLines: 2,
            decoration: InputDecoration(labelText: s.t('place_about')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: area,
                  decoration: InputDecoration(labelText: s.t('place_area')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: city,
                  decoration: InputDecoration(labelText: s.t('place_city')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: address,
                  decoration: InputDecoration(labelText: s.t('place_address')),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 54,
                child: IconButton.filledTonal(
                  tooltip: s.t('place_pick_on_map'),
                  onPressed: _pickLocation,
                  icon: const Icon(Icons.map_outlined),
                ),
              ),
            ],
          ),
          if (lat != null && lng != null)
            VenueMapCard(
              address: address.text,
              lat: lat,
              lng: lng,
              height: 120,
            ),
          const SizedBox(height: 10),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: s.t('place_phone')),
          ),
          const SizedBox(height: 18),
          Text(
            s.t('owner_pay_title'),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              s.t('pay_number_field'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: t.hintColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: payNumber,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: '01xxxxxxxxx'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: payMethod,
            decoration: InputDecoration(labelText: s.t('pay_method_field')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: depFixed,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.t('deposit_fixed_field'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: depPct,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.t('deposit_percent_field'),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Text(
              s.t('deposit_hint'),
              style: TextStyle(fontSize: 11.5, height: 1.6, color: t.hintColor),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Time12Field(
                  label: s.t('place_opens'),
                  value: openAt.text,
                  onChanged: (v) => setState(() => openAt.text = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Time12Field(
                  label: s.t('place_closes'),
                  value: closeAt.text,
                  onChanged: (v) => setState(() => closeAt.text = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: features,
            decoration: InputDecoration(
              labelText: s.t('place_features'),
              helperText: s.t('place_features_hint'),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? '...' : s.t('place_send')),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              s.t('place_review_note'),
              style: TextStyle(fontSize: 11.5, height: 1.6, color: t.hintColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// تأكيد حذف منشأة، وبيقول اسم اللي بيتحذف.
class DeleteUnitDialog extends StatelessWidget {
  final String name;
  const DeleteUnitDialog({super.key, required this.name});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return DairaDialog(
      title: s.t('unit_delete'),
      body: TP('unit_delete_q', {'n': name}),
      cancelLabel: s.t('cancel'),
      confirmLabel: s.t('delete_word'),
      danger: true,
    );
  }
}

/// كارت المكان في «أماكني»: الاسم، النوع والمنطقة، الحالة، سبب الرفض، والأزرار.
class PlaceCard extends StatelessWidget {
  final Map<String, dynamic> place;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const PlaceCard({
    super.key,
    required this.place,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final st = '${place['status']}';
    final color = st == 'approved'
        ? kMint
        : st == 'rejected'
        ? kPink
        : kAmber;
    final where = [
      place['area'],
      place['city'],
    ].where((e) => '${e ?? ''}'.trim().isNotEmpty).join(T('comma'));
    final sub = [
      '${place['type_ar'] ?? ''}'.trim(),
      where,
    ].where((e) => e.isNotEmpty).join(' · ');
    final note = '${place['review_note'] ?? ''}'.trim();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${place['name']}',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.t('est_$st'),
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (sub.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    sub,
                    style: TextStyle(fontSize: 12.5, color: t.hintColor),
                  ),
                ),
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: kPink.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      note,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kPink,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: Text(
                            s.t('place_edit'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: onDelete,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kDanger,
                            side: BorderSide(
                              color: kDanger.withValues(alpha: .55),
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                          ),
                          label: Text(
                            s.t('delete_word'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// تأكيد حذف مكان من «أماكني».
class DeletePlaceDialog extends StatelessWidget {
  final String name;
  const DeletePlaceDialog({super.key, required this.name});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return DairaDialog(
      title: s.t('place_delete'),
      body: TP('place_delete_q', {'n': name}),
      cancelLabel: s.t('cancel'),
      confirmLabel: s.t('delete_word'),
      danger: true,
    );
  }
}

/// تأكيد عمل مواعيد أسبوع كامل لوحدة.
class WeekSlotsDialog extends StatelessWidget {
  final bool table;
  const WeekSlotsDialog({super.key, required this.table});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return DairaDialog(
      title: s.t('slots_week_btn'),
      body: s.t(table ? 'slots_week_table_q' : 'slots_week_q'),
      cancelLabel: s.t('cancel'),
      confirmLabel: s.t('slots_week_btn'),
    );
  }
}
