import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';

String _dur(int m, AppState s) {
  if (m <= 0) return '0 ${s.t('study_min')}';
  if (m < 60) return '$m ${s.t('study_min')}';
  final h = m ~/ 60, r = m % 60;
  return r == 0 ? '$h ${s.t('study_hour')}' : '$h ${s.t('study_hour')} $r ${s.t('study_min')}';
}

String _day(dynamic iso) {
  final d = DateTime.tryParse((iso ?? '').toString())?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final diff = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  final day = diff == 0 ? T('plus_today') : diff == 1 ? T('tomorrow') : diff == -1 ? T('yesterday') : '${d.day}/${d.month}';
  return '$day · ${hm12(d.hour, d.minute)}';
}

Widget _bar(double v, Color c) => ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(
  value: v.clamp(0.0, 1.0), minHeight: 8, backgroundColor: c.withOpacity(0.15), valueColor: AlwaysStoppedAnimation(c)));

/// Study challenges. Progress always comes from the timer sessions, computed by the database.
class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});
  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  List<Map<String, dynamic>>? list;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try { final r = await s.api.challenges(); if (mounted) setState(() => list = r); }
    catch (e) { if (mounted) { setState(() => list ??= []); toast(context, s.err(e), kind: ToastKind.error); } }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(title: Text(s.t('challenges'))),
      body: RefreshIndicator(onRefresh: load, child: list == null
        ? const Center(child: DairaLoader())
        : list!.isEmpty
          ? ListView(children: [SizedBox(height: 360, child: EmptyState(Icons.emoji_events_outlined, s.t('no_challenges')))])
          : ListView.separated(padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad), itemCount: list!.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, i) {
            final c = list![i];
            final target = (c['target_minutes'] as num?)?.toInt() ?? 1;
            final mine = (c['my_minutes'] as num?)?.toInt() ?? 0;
            final done = c['my_done'] == true;
            final ended = (DateTime.tryParse('${c['ends_at']}')?.toLocal().isBefore(DateTime.now())) ?? false;
            return Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => ChallengeScreen(id: (c['id'] as num).toInt())));
              load();
            }, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.18), borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.emoji_events_rounded, color: accentOn(context), size: 20)),
                const SizedBox(width: 10),
                Expanded(child: Text('${c['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis)),
                Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(
                  color: (ended ? Colors.grey : kSlate).withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
                  child: Text(s.t(ended ? 'ch_closed' : 'ch_open'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ended ? Colors.grey : kSlate))),
              ]),
              const SizedBox(height: 8),
              Text('${s.t('ch_target')}: ${_dur(target, s)} · ${s.t('ch_ends')}: ${_day(c['ends_at'])}', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
              const SizedBox(height: 10),
              _bar(mine / target, done ? kSlate : kPrimary),
              const SizedBox(height: 6),
              Row(children: [
                Text('${_dur(mine, s)} / ${_dur(target, s)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (done) Row(children: [Icon(Icons.check_circle_rounded, size: 15, color: accentOn(context)), const SizedBox(width: 4), Text(s.t('ch_done'), style: TextStyle(fontSize: 12, color: accentOn(context), fontWeight: FontWeight.w700))])
                else Text('${c['members']} ${s.t('ch_members')}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
              ]),
            ]))));
          })),
    );
  }
}

class ChallengeScreen extends StatefulWidget {
  final int id;
  const ChallengeScreen({super.key, required this.id});
  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  Map<String, dynamic>? c;
  bool busy = false;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try { final r = await s.api.challengeDetail(widget.id); if (mounted) setState(() => c = r); }
    catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
  }

  Future<void> _toggle() async {
    final s = context.read<AppState>();
    final joined = c?['my_joined'] == true;
    setState(() => busy = true);
    try {
      if (joined) { await s.api.leaveChallenge(widget.id); if (mounted) toast(context, s.t('ch_left'), kind: ToastKind.done); }
      else { await s.api.joinChallenge(widget.id); if (mounted) toast(context, s.t('ch_joined'), kind: ToastKind.done); }
      await load();
    } catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = c;
    if (d == null) return Scaffold(appBar: AppBar(), body: const Center(child: DairaLoader()));
    final target = (d['target_minutes'] as num?)?.toInt() ?? 1;
    final mine = (d['my_minutes'] as num?)?.toInt() ?? 0;
    final done = d['my_done'] == true;
    final joined = d['my_joined'] == true;
    final open = d['open'] == true;
    final board = (d['leaderboard'] as List?)?.cast<Map>() ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text('${d['title']}', maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${s.t('ch_target')}: ${_dur(target, s)}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            Text('${d['members'] ?? 0} ${s.t('ch_members')}', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          ]),
          const SizedBox(height: 6),
          Text('${s.t('ch_started')}: ${_day(d['starts_at'])} · ${s.t('ch_ends')}: ${_day(d['ends_at'])}', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          if (('${d['description'] ?? ''}').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${d['description']}', style: const TextStyle(height: 1.45))),
          const SizedBox(height: 12),
          Row(children: [
            Text(s.t('ch_my_progress'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            const Spacer(),
            Text('${_dur(mine, s)} / ${_dur(target, s)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
          const SizedBox(height: 8),
          _bar(mine / target, done ? kSlate : kPrimary),
          if (done) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [
            Icon(Icons.check_circle_rounded, size: 16, color: accentOn(context)), const SizedBox(width: 6),
            Text(s.t('ch_done'), style: TextStyle(color: accentOn(context), fontWeight: FontWeight.w700, fontSize: 13))])),
          const SizedBox(height: 6),
          Text(s.t('ch_hint'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor, height: 1.4)),
        ]))),
        const SizedBox(height: 12),
        if (open) joined
          ? FilledButton.tonal(onPressed: busy ? null : _toggle, child: Text(s.t('ch_leave')))
          : FilledButton(onPressed: busy ? null : _toggle, child: Text(s.t('ch_join'))),
        if (!open) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Center(child: Text(s.t('ch_closed'), style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.grey)))),
        const SizedBox(height: 18),
        Text(s.t('ch_board'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (board.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(s.t('ch_board_empty'), style: TextStyle(color: Theme.of(context).hintColor, height: 1.4)))
        else
          for (var i = 0; i < board.length; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
            SizedBox(width: 22, child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w800, color: i == 0 ? kSlate : Theme.of(context).hintColor))),
            Avatar(photo: board[i]['photo'], name: '${board[i]['name'] ?? ''}', size: 32),
            const SizedBox(width: 10),
            Expanded(child: Text('${board[i]['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (board[i]['done'] == true) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.check_circle_rounded, size: 15, color: accentOn(context))),
            const SizedBox(width: 8),
            Text(_dur((board[i]['minutes'] as num?)?.toInt() ?? 0, s), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ])),
      ])),
    );
  }
}
