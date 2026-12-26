import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'need.dart';
import 'need.dart';
import '../strings.dart';
import '../maps_link.dart';
import 'chat.dart';
import 'notifications.dart';
import 'booking_done.dart';
import '../glass_theme.dart';

String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _dayLabel(AppState s, DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
  if (diff == 0) return s.t('today');
  if (diff == 1) return s.t('tomorrow');
  return s.t('d${d.weekday}');
}

String shortDate(dynamic d) {
  final v = DateTime.tryParse((d ?? '').toString());
  return v == null ? '' : '${v.day}/${v.month}';
}

String _money(int n, AppState s) => TP('egp_n', {'n': n});
String startText(dynamic iso) => clock12(iso);

/// Browse pitches with search, type and price filters.
class FootballTab extends StatefulWidget {
  const FootballTab({super.key});
  @override
  State<FootballTab> createState() => _FootballTabState();
}

class _FootballTabState extends State<FootballTab> {
  final q = TextEditingController();
  String? type;
  String? kind;
  int? maxPrice;
  List<Map<String, dynamic>>? list;
  List<Map<String, dynamic>> noUnits = [];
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
      final r = await s.api.pitches(
        q: q.text.trim(),
        type: type,
        maxPrice: maxPrice,
        date: _dateKey(DateTime.now()),
      );
      List<Map<String, dynamic>> empty = [];
      try {
        empty = await s.api.placesNoUnits();
      } catch (_) {}
      if (mounted)
        setState(() {
          list = r;
          noUnits = empty;
        });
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
    final all = list ?? const <Map<String, dynamic>>[];
    final shownList = kind == null
        ? all
        : all
              .where(
                (p) => ('${p['unit_kind']}' == 'table') == (kind == 'cafe'),
              )
              .toList();
    final shownNo = kind == null
        ? noUnits
        : noUnits.where((e) => '${e['type_key']}' == kind).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(s.t('football')),
        actions: [
          IconButton(
            tooltip: s.t('need_player'),
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NeedListScreen()),
            ),
          ),
          IconButton(
            tooltip: s.t('my_bookings'),
            icon: const Icon(Icons.event_note_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
            ),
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
                hintText: s.t('search_pitch'),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
            child: KindFilter(
              kind: kind,
              onChanged: (k) => setState(() => kind = k),
            ),
          ),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              child: list == null
                  ? const Center(child: DairaLoader())
                  : (shownList.isEmpty && shownNo.isEmpty)
                  ? ListView(
                      children: [
                        SizedBox(
                          height: 380,
                          child: EmptyState(
                            Icons.sports_soccer,
                            s.t('no_pitches'),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        kTabBarListPad,
                      ),
                      children: [
                        if (shownNo.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 8),
                            child: Text(
                              s.t('no_units_hint'),
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.6,
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                          ),
                          for (final e in shownNo)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: NoUnitsPlaceCard(place: e),
                            ),
                          const SizedBox(height: 6),
                        ],
                        for (final p in shownList)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: PitchCard(
                              p: p,
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PitchScreen(pitch: p),
                                  ),
                                );
                                load();
                              },
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// فلتر نوع المكان: الكل / نادي / كافيه.
class KindFilter extends StatelessWidget {
  const KindFilter({super.key, required this.kind, required this.onChanged});
  final String? kind;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Row(
      children: [
        for (final k in const <String?>[null, 'club', 'cafe'])
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(
                k == null
                    ? s.t('all')
                    : s.t(k == 'club' ? 'unit_pitch' : 'unit_table'),
              ),
              selected: kind == k,
              onSelected: (_) => onChanged(k),
            ),
          ),
      ],
    );
  }
}

class PitchCard extends StatelessWidget {
  final Map<String, dynamic> p;
  final VoidCallback onTap;
  const PitchCard({required this.p, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final fac = (p['facilities'] as List?)?.cast<String>() ?? const <String>[];
    final free = p['free_slots'];
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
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
                      color: accentOn(context).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sports_soccer_rounded,
                      color: accentOn(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p['name'] ?? '',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accentOn(context).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${p['pitch_type']}v${p['pitch_type']}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accentOn(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                [p['area'], p['city']]
                    .where((x) => x != null && x.toString().isNotEmpty)
                    .join(' · '),
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).hintColor,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _money((p['price_per_hour'] ?? 0) as int, s),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    s.t(
                      '${p['unit_kind']}' == 'table' ? 'per_table' : 'per_hour',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                  const Spacer(),
                  if (free != null)
                    Text(
                      '${free} ${s.t('free_today')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: (free as int) > 0
                            ? kSlate
                            : Theme.of(context).hintColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              if (fac.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final f in fac)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              f == 'lighting'
                                  ? Icons.lightbulb_outline_rounded
                                  : f == 'showers'
                                  ? Icons.shower_outlined
                                  : Icons.local_parking_rounded,
                              size: 15,
                              color: Theme.of(context).hintColor,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              s.t('fac_$f'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                          ],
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

/// Pitch details, the week's slots, and booking a slot.
class PitchScreen extends StatefulWidget {
  final Map<String, dynamic> pitch;
  const PitchScreen({super.key, required this.pitch});
  @override
  State<PitchScreen> createState() => _PitchScreenState();
}

class _PitchScreenState extends State<PitchScreen> {
  late DateTime day = DateTime.now();
  List<Map<String, dynamic>>? slots;
  Map<String, dynamic>? pay;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
    loadPay();
  }

  Future<void> loadPay() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.pitchPay((widget.pitch['id'] as num).toInt());
      if (mounted) setState(() => pay = r);
    } catch (_) {}
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final r = await s.api.pitchSlots(
        (widget.pitch['id'] as num).toInt(),
        _dateKey(day),
      );
      if (mounted) setState(() => slots = r);
    } catch (e) {
      if (mounted) {
        setState(() => slots ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _book(Map<String, dynamic> slot) async {
    final s = context.read<AppState>();
    final p = widget.pitch;
    final minutes = (slot['minutes'] ?? 60) as int;
    final price = ((slot['price'] ?? p['price_per_hour']) ?? 0) as int;
    final perTable = '${p['unit_kind']}' == 'table';
    final total = perTable ? price : (price * minutes / 60).ceil();
    final dep = depositFor(pay, total);
    var players = int.tryParse('${p['pitch_type']}') ?? 10;
    var vis = 'public';
    final note = TextEditingController();
    final ok = await showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) {
          final per = (total / players).ceil();
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(c).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${p['name']} · ${clock12(slot['start_time'])}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_dayLabel(s, day)} ${day.day}/${day.month} · $minutes ${s.lang == 'ar' ? T('minutes') : 'min'}',
                      style: TextStyle(color: Theme.of(c).hintColor),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          s.t('players_n'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: players > 2
                              ? () => setSheet(() => players--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$players',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: players < 30
                              ? () => setSheet(() => players++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.t('visibility'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final v in ['public', 'friends', 'invite'])
                          ChoiceChip(
                            label: Text(s.t('vis_$v')),
                            selected: vis == v,
                            onSelected: (_) => setSheet(() => vis = v),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: note,
                      maxLength: 200,
                      decoration: InputDecoration(hintText: s.t('note_opt')),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accentOn(context).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$per',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: accentOn(context),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${s.t('per_player')} · ${_money(price, s)} ${s.t(perTable ? 'per_table' : 'per_hour')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(c).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (dep != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kAmber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.payments_outlined,
                                size: 18,
                                color: kAmber,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${s.t('deposit_word')}: ${TP('egp_n', {'n': dep})}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(s.t('book_now')),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (ok != true) return;
    try {
      final id = await s.api.createBooking(
        slotId: (slot['slot_id'] as num).toInt(),
        date: _dateKey(day),
        players: players,
        visibility: vis,
        note: note.text.trim(),
      );
      if (!mounted) return;
      load();
      await _confirmation(id);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// بعد الحجز: شاشة التأكيد الكاملة.
  Future<void> _confirmation(int bookingId) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingConfirmedScreen(bookingId: bookingId),
      ),
    );
    if (mounted) load();
  }

  Future<void> _unusedGuard() async {}

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = widget.pitch;
    final fac = (p['facilities'] as List?)?.cast<String>() ?? const <String>[];
    final days = List.generate(7, (i) => DateTime.now().add(Duration(days: i)));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          p['name'] ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [p['area'], p['city']]
                        .where((x) => x != null && x.toString().isNotEmpty)
                        .join(' · '),
                    style: TextStyle(color: Theme.of(context).hintColor),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        _money((p['price_per_hour'] ?? 0) as int, s),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        s.t(
                          '${p['unit_kind']}' == 'table'
                              ? 'per_table'
                              : 'per_hour',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${p['pitch_type']}v${p['pitch_type']}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: accentOn(context),
                        ),
                      ),
                    ],
                  ),
                  if ((p['description'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        p['description'],
                        style: const TextStyle(height: 1.4),
                      ),
                    ),
                  if (fac.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        fac.map((f) => s.t('fac_$f')).join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  if ((p['phone'] ?? '').toString().isNotEmpty ||
                      (p['map_url'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        children: [
                          if ((p['phone'] ?? '').toString().isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: '${p['phone']}'),
                                );
                                toast(
                                  context,
                                  s.t('copied'),
                                  kind: ToastKind.done,
                                );
                              },
                              icon: const Icon(Icons.phone_outlined, size: 18),
                              label: Text(
                                '${p['phone']}',
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                          if ((p['map_url'] ?? '').toString().isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: '${p['map_url']}'),
                                );
                                toast(
                                  context,
                                  s.t('copied'),
                                  kind: ToastKind.done,
                                );
                              },
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: Text(s.t('map')),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          PitchPayCard(pay: pay),
          const SizedBox(height: 14),
          Text(
            s.t('slots'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = days[i];
                final on =
                    d.year == day.year &&
                    d.month == day.month &&
                    d.day == day.day;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() => day = d);
                    load();
                  },
                  child: Container(
                    width: 74,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: on ? kPrimary : Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: on ? kPrimary : Theme.of(context).dividerColor,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _dayLabel(s, d),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: on
                                ? Colors.white
                                : Theme.of(context).hintColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${d.day}/${d.month}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: on ? Colors.white : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (slots != null && slots!.isEmpty && !busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  s.t('no_slots'),
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sl in slots ?? const <Map<String, dynamic>>[])
                MemberSlotChip(
                  slot: sl,
                  onTap: (sl['taken'] == true || sl['past'] == true)
                      ? null
                      : () => _book(sl),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.t('cutoff_hint'),
            style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
          ),
        ],
      ),
    );
  }
}

/// One bookable slot on the member side: time, price, and its state.
class MemberSlotChip extends StatelessWidget {
  const MemberSlotChip({super.key, required this.slot, this.onTap});
  final Map<String, dynamic> slot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final taken = slot['taken'] == true, past = slot['past'] == true;
    final off = taken || past;
    final price = (slot['price'] as num?)?.toInt();
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: off
              ? Theme.of(context).cardTheme.color?.withOpacity(0.5)
              : kPrimary.withOpacity(0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: off
                ? Theme.of(context).dividerColor
                : kPrimary.withOpacity(0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              clock12(slot['start_time']),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: off ? Theme.of(context).hintColor : null,
              ),
            ),
            if (price != null)
              Text(
                _money(price, s),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: off ? Theme.of(context).hintColor : kSlate,
                ),
              ),
            Text(
              taken
                  ? s.t('slot_taken')
                  : past
                  ? s.t('slot_in_past')
                  : s.t('book'),
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The player's own bookings, with cancel.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Map<String, dynamic>>? list;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myBookings();
      if (mounted) setState(() => list = r);
    } catch (e) {
      if (mounted) {
        setState(() => list ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    }
  }

  Future<void> _rate(Map<String, dynamic> b) async {
    final s = context.read<AppState>();
    var stars = 5;
    final ctl = TextEditingController();
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => DairaDialog(
          title: '${b['pitch_name']}',
          cancelLabel: T('cancel'),
          confirmLabel: T('save'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setD(() => stars = i),
                      icon: Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 30,
                        color: const Color(0xFFFFB020),
                      ),
                    ),
                ],
              ),
              TextField(
                controller: ctl,
                maxLength: 200,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: T('write_review_optional'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    try {
      await s.api.ratePitch(
        bookingId: (b['id'] as num).toInt(),
        stars: stars,
        comment: ctl.text.trim(),
      );
      if (mounted) {
        toast(context, T('thanks_rating'));
        load();
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// شات خاص مع صاحب المكان بخصوص الحجز.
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
        'day': shortDate(b['play_date']),
        'time': startText(b['starts_at']),
        'place': '${b['pitch_name'] ?? ''}',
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

  Color _statusColor(String st) => st == 'confirmed'
      ? kSlate
      : st == 'cancelled'
      ? kPink
      : st == 'completed'
      ? kPrimary
      : const Color(0xFFFFB020);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('my_bookings')),
        actions: const [NotifBell()],
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: list == null
            ? const Center(child: DairaLoader())
            : list!.isEmpty
            ? ListView(
                children: [
                  SizedBox(
                    height: 400,
                    child: EmptyState(
                      Icons.event_busy_rounded,
                      s.t('no_bookings'),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: list!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final b = list![i];
                  final st = '${b['status']}';
                  final canCancel = b['can_cancel'] == true;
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
                                  '${b['pitch_name']}',
                                  style: const TextStyle(
                                    fontSize: 16,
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
                                  color: _statusColor(st).withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  s.t('b_$st'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _statusColor(st),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              final where =
                                  [b['area'], b['city'], b['pitch_name']]
                                      .where(
                                        (e) => '${e ?? ''}'.trim().isNotEmpty,
                                      )
                                      .join(', ');
                              openInMaps(context, address: where);
                            },
                            child: Row(
                              children: [
                                Icon(
                                  Icons.place_outlined,
                                  size: 14,
                                  color: Theme.of(context).hintColor,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${b['area'] ?? ''} · ${shortDate(b['play_date'])} · ${startText(b['starts_at'])} · ${b['minutes']} ${s.lang == 'ar' ? T('minutes') : 'min'}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).hintColor,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.north_east_rounded,
                                  size: 12,
                                  color: Theme.of(context).hintColor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${b['players']} ${s.t('player')} · ${s.t('vis_${b['visibility']}')} · ${b['cost_per_player']} ${s.t('per_player')}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                          if ((b['note'] ?? '').toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${b['note']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: OutlinedButton.icon(
                                onPressed: () => _contact(b),
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  s.t('contact'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (b['can_rate'] == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: FilledButton.tonalIcon(
                                  onPressed: () => _rate(b),
                                  icon: const Icon(
                                    Icons.star_outline_rounded,
                                    size: 18,
                                  ),
                                  label: Text(T('rate_pitch')),
                                ),
                              ),
                            ),
                          if (b['my_stars'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  for (var i = 1; i <= 5; i++)
                                    Icon(
                                      i <= (b['my_stars'] as num).toInt()
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 16,
                                      color: const Color(0xFFFFB020),
                                    ),
                                  const SizedBox(width: 6),
                                  Text(
                                    T('your_rating'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Theme.of(context).hintColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (canCancel)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton.icon(
                                  onPressed: () async {
                                    if (!await confirmDialog(
                                      context,
                                      s,
                                      s.t('confirm'),
                                    ))
                                      return;
                                    try {
                                      await s.api.cancelBooking(
                                        (b['id'] as num).toInt(),
                                      );
                                      if (mounted) {
                                        toast(
                                          context,
                                          s.t('cancelled_ok'),
                                          kind: ToastKind.done,
                                        );
                                        load();
                                      }
                                    } catch (e) {
                                      if (mounted)
                                        toast(
                                          context,
                                          s.err(e),
                                          kind: ToastKind.error,
                                        );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 18,
                                    color: kPink,
                                  ),
                                  label: Text(
                                    s.t('cancel_booking'),
                                    style: const TextStyle(color: kPink),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// كارت العربون ورقم التحويل اللي العضو بيشوفه قبل الحجز.
class PitchPayCard extends StatelessWidget {
  final Map<String, dynamic>? pay;
  const PitchPayCard({super.key, required this.pay});

  String _text(AppState s) {
    final p = pay;
    if (p == null) return s.t('no_deposit_place');
    final kind = '${p['deposit_kind'] ?? 'none'}';
    if (kind == 'fixed')
      return TP('egp_n', {'n': (p['deposit_fixed'] as num?)?.toInt() ?? 0});
    if (kind == 'percent')
      return '${(p['deposit_percent'] as num?)?.toInt() ?? 0}٪';
    return s.t('no_deposit_place');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final num = '${pay?['pay_number'] ?? ''}'.trim();
    final meth = '${pay?['pay_method'] ?? ''}'.trim();
    final txt = _text(s);
    final none = txt == s.t('no_deposit_place');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    s.t('deposit_word'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    txt,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: none ? t.hintColor : kSlate,
                    ),
                  ),
                ],
              ),
              if (num.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Text(
                        num,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (meth.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: Text(
                            meth,
                            style: TextStyle(fontSize: 12, color: t.hintColor),
                          ),
                        ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: num));
                          toast(context, s.t('copied'), kind: ToastKind.done);
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(
                          s.t('copy_number'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    s.t('no_pay_number'),
                    style: TextStyle(fontSize: 12, color: t.hintColor),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  s.t('deposit_line'),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    color: t.hintColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مكان متوافق عليه ولسه مفيش فيه ولا منشأة، بيظهر في تاب «منشآت».
class NoUnitsPlaceCard extends StatelessWidget {
  final Map<String, dynamic> place;
  const NoUnitsPlaceCard({super.key, required this.place});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final where = [
      place['area'],
      place['city'],
    ].where((e) => '${e ?? ''}'.trim().isNotEmpty).join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: kAmber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: kAmber,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${place['name'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (where.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        where,
                        style: TextStyle(fontSize: 11.5, color: t.hintColor),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      s.t('no_units_place'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: kAmber,
                        fontWeight: FontWeight.w700,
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
  }
}
