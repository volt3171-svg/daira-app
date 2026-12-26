import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../share_sheet.dart';
import 'event_room.dart';
import 'spots.dart';
import '../strings.dart';

String _dt(dynamic iso) {
  final v = DateTime.tryParse((iso ?? '').toString())?.toLocal();
  if (v == null) return '';
  final now = DateTime.now();
  final diff = DateTime(v.year, v.month, v.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  final day = diff == 0 ? T('plus_today') : diff == 1 ? T('tomorrow') : '${v.day}/${v.month}';
  return '$day · ${hm12(v.hour, v.minute)}';
}
String _money(int n, AppState s) => n == 0 ? T('free_word') : TP('egp_n', {'n': n});

class EventsTab extends StatefulWidget {
  const EventsTab({super.key});
  @override
  State<EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<EventsTab> {
  final q = TextEditingController();
  String? type;
  List<Map<String, dynamic>>? list;
  bool busy = false;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try { final r = await s.api.events(type: type ?? '', q: q.text.trim()); if (mounted) setState(() => list = r); }
    catch (e) { if (mounted) { setState(() => list ??= []); toast(context, s.err(e), kind: ToastKind.error); } }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(title: Text(s.t('events')), actions: [
        IconButton(tooltip: s.t('study_spots'), icon: const Icon(Icons.menu_book_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudySpotsScreen()))),
        IconButton(tooltip: s.t('my_events'), icon: const Icon(Icons.event_available_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEventsScreen()))),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: TextField(controller: q, onSubmitted: (_) => load(),
          onChanged: (_) { if (q.text.trim().length >= 2 || q.text.isEmpty) load(); },
          decoration: InputDecoration(hintText: s.t('search_events'), prefixIcon: const Icon(Icons.search_rounded)))),
        SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
          for (final t in [null, 'tournament', 'study', 'meetup']) Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(
            label: Text(t == null ? s.t('all') : s.t('ev_$t')), selected: type == t, onSelected: (_) { setState(() => type = t); load(); })),
        ])),
        if (busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(child: RefreshIndicator(onRefresh: load, child: list == null
          ? const Center(child: DairaLoader())
          : list!.isEmpty
            ? ListView(children: [SizedBox(height: 380, child: EmptyState(Icons.event_outlined, s.t('no_events')))])
            : ListView.separated(padding: const EdgeInsets.fromLTRB(12, 4, 12, kTabBarListPad), itemCount: list!.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, i) {
              final e = list![i];
              final taken = (e['taken'] ?? 0) as int, max = (e['max_participants'] ?? 0) as int;
              final cancelled = '${e['status']}' == 'cancelled';
              return Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => EventScreen(id: (e['id'] as num).toInt())));
                load();
              }, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.18), borderRadius: BorderRadius.circular(12)),
                    child: Icon(e['type'] == 'tournament' ? Icons.emoji_events_rounded : e['type'] == 'study' ? Icons.menu_book_rounded : Icons.groups_rounded, color: accentOn(context), size: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${e['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis)),
                  if (cancelled) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: kPink.withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
                    child: Text(s.t('cancelled'), style: const TextStyle(fontSize: 11, color: kPink, fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 8),
                Text('${_dt(e['starts_at'])} · ${e['area'] ?? ''}', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
                const SizedBox(height: 6),
                Row(children: [
                  Text('$taken/$max', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(width: 6), Text(s.t('registered_n'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                  const Spacer(),
                  Text(_money((e['fee'] ?? 0) as int, s), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ]),
                if (e['my_status'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.t('reg_${e['my_status']}'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentOn(context)))),
              ]))));
            }))),
      ]),
    );
  }
}

class EventScreen extends StatefulWidget {
  final int id;
  const EventScreen({super.key, required this.id});
  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  Map<String, dynamic>? e;
  bool busy = false;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try { final r = await s.api.eventDetail(widget.id); if (mounted) setState(() => e = r); }
    catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
  }

  Future<void> _toggle() async {
    final s = context.read<AppState>();
    final st = e?['my_status'];
    setState(() => busy = true);
    try {
      if (st == 'registered' || st == 'waitlisted') {
        await s.api.unregisterEvent(widget.id);
        if (mounted) toast(context, s.t('unregistered'), kind: ToastKind.error);
      } else {
        final r = await s.api.registerEvent(widget.id);
        if (mounted) toast(context, r == 'waitlisted' ? s.t('on_waitlist') : s.t('registered_ok'), kind: ToastKind.done);
      }
      load();
    } catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = e;
    if (d == null) return Scaffold(appBar: AppBar(), body: const Center(child: DairaLoader()));
    final st = d['my_status'];
    final parts = (d['participants'] as List?)?.cast<Map>() ?? const [];
    final open = d['registration_open'] == true;
    return Scaffold(
      appBar: AppBar(title: Text('${d['title']}', maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
        IconButton(tooltip: s.t('share'), icon: const Icon(Icons.ios_share_rounded),
          onPressed: () => showShareSheet(context, kind: 'event', id: widget.id, name: '${d['title']}')),
      ]),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
              child: Text(s.t('ev_${d['type']}'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentOn(context)))),
            const Spacer(),
            Text(_money((d['fee'] ?? 0) as int, s), style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          Text('${_dt(d['starts_at'])}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('${d['area'] ?? ''}${(d['city'] ?? '') != '' ? ' · ${d['city']}' : ''}', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
          if ((d['description'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${d['description']}', style: const TextStyle(height: 1.45))),
          const SizedBox(height: 10),
          Row(children: [
            Text('${d['taken']}/${d['max_participants']}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(width: 6), Text(s.t('registered_n'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            if ((d['waitlisted'] ?? 0) > 0) Padding(padding: const EdgeInsets.only(right: 10), child: Text('· ${d['waitlisted']} ${s.t('waiting')}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor))),
          ]),
          if (d['reg_deadline'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${s.t('deadline')}: ${_dt(d['reg_deadline'])}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor))),
        ]))),
        const SizedBox(height: 12),
        if ('${d['status']}' == 'cancelled')
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(s.t('event_cancelled'), style: const TextStyle(color: kPink, fontWeight: FontWeight.w700))))
        else if (st == 'registered' || st == 'waitlisted')
          FilledButton.tonal(onPressed: busy ? null : _toggle, child: Text(st == 'waitlisted' ? s.t('leave_waitlist') : s.t('unregister')))
        else if (open)
          FilledButton(onPressed: busy ? null : _toggle, child: Text(s.t('register_ev'))),
        if (st != null) Padding(padding: const EdgeInsets.only(top: 10), child: Center(child: Text(s.t('reg_$st'), style: TextStyle(fontWeight: FontWeight.w700, color: accentOn(context))))),
        if (st != null || s.isSuperAdmin) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
          Expanded(child: FilledButton.tonalIcon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventRoomScreen(id: widget.id, title: '${d['title']}', isTournament: '${d['type']}' == 'tournament'))),
            icon: const Icon(Icons.forum_outlined, size: 18), label: Text(T('event_chat')))),
        ])),
        if (parts.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('${s.t('participants')} (${parts.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final p in parts) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
            Avatar(photo: p['photo'], name: '${p['name'] ?? ''}', size: 32),
            const SizedBox(width: 8),
            Expanded(child: Text('${p['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600))),
            if ('${p['status']}' == 'attended') Text(s.t('attended'), style: TextStyle(fontSize: 11, color: accentOn(context))),
            if ('${p['status']}' == 'no_show') Text(s.t('no_show'), style: const TextStyle(fontSize: 11, color: kPink)),
          ])),
        ],
      ])),
    );
  }
}

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({super.key});
  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> {
  List<Map<String, dynamic>>? list;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try { final r = await s.api.myEvents(); if (mounted) setState(() => list = r); }
    catch (e) { if (mounted) { setState(() => list ??= []); toast(context, s.err(e), kind: ToastKind.error); } }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_events'))),
      body: RefreshIndicator(onRefresh: load, child: list == null
        ? const Center(child: DairaLoader())
        : list!.isEmpty
          ? ListView(children: [SizedBox(height: 380, child: EmptyState(Icons.event_available_outlined, s.t('no_events')))])
          : ListView.separated(padding: const EdgeInsets.all(12), itemCount: list!.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, i) {
            final e = list![i];
            final st = '${e['status']}';
            final color = st == 'registered' ? kSlate : st == 'waitlisted' ? const Color(0xFFFFB020) : st == 'attended' ? kPrimary : st == 'no_show' ? kPink : Theme.of(context).hintColor;
            return Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => EventScreen(id: (e['event_id'] as num).toInt())));
              load();
            }, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${e['title']}', style: const TextStyle(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)),
                Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
                  child: Text(s.t('reg_$st'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color))),
              ]),
              const SizedBox(height: 4),
              Text('${_dt(e['starts_at'])} · ${e['area'] ?? ''}', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
            ]))));
          })),
    );
  }
}
