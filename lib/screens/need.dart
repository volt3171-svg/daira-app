import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';
import '../glass_theme.dart';

String _d(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _day(AppState s, dynamic d) {
  final v = DateTime.tryParse((d ?? '').toString());
  if (v == null) return '';
  final now = DateTime.now();
  final diff = DateTime(
    v.year,
    v.month,
    v.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (diff == 0) return s.t('today');
  if (diff == 1) return s.t('tomorrow');
  return '${v.day}/${v.month}';
}

String _when(AppState s, dynamic startsAt, dynamic time) {
  final v = DateTime.tryParse((startsAt ?? '').toString())?.toLocal();
  if (v == null) return '${_day(s, startsAt)} ${clock12(time)}';
  return '${_day(s, startsAt)} · ${hm12(v.hour, v.minute)}';
}

const _posKeys = ['gk', 'def', 'mid', 'att'];
const _skillKeys = ['any', 'beginner', 'intermediate', 'advanced'];

class NeedListScreen extends StatefulWidget {
  const NeedListScreen({super.key});
  @override
  State<NeedListScreen> createState() => _NeedListScreenState();
}

class _NeedListScreenState extends State<NeedListScreen> {
  final q = TextEditingController();
  List<Map<String, dynamic>>? list;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final r = await s.api.needPosts(
        q: q.text.trim(),
        area: (s.me?['city'] ?? '').toString(),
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
      appBar: AppBar(
        title: Text(s.t('need_player')),
        actions: [
          IconButton(
            tooltip: s.t('my_requests'),
            icon: const Icon(Icons.assignment_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyNeedRequestsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: GlassPillButton(
        icon: Icons.add,
        label: s.t('new_need'),
        onTap: () async {
          final made = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateNeedScreen()),
          );
          if (made == true) load();
        },
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              controller: q,
              onSubmitted: (_) => load(),
              onChanged: (_) {
                if (q.text.trim().length >= 2 || q.text.isEmpty) load();
              },
              decoration: InputDecoration(
                hintText: s.t('search_pitch'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                s.t('need_hint'),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: LinearProgressIndicator(minHeight: 2),
            ),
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
                            Icons.group_add_outlined,
                            s.t('no_need'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                      itemCount: list!.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = list![i];
                        final taken = (p['taken'] ?? 0) as int,
                            spots = (p['spots'] ?? 0) as int;
                        final left = spots - taken;
                        final pos =
                            (p['positions'] as List?)?.cast<String>() ??
                            const <String>[];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => NeedPostScreen(
                                    id: (p['id'] as num).toInt(),
                                  ),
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
                                      Avatar(
                                        photo: p['creator_photo'],
                                        name: '${p['creator_name'] ?? ''}',
                                        size: 34,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${p['creator_name'] ?? ''}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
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
                                          color: (left > 0 ? kSlate : kPink)
                                              .withOpacity(0.18),
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: Text(
                                          left > 0
                                              ? '$left ${s.t('spots_left')}'
                                              : s.t('post_full'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: left > 0 ? kSlate : kPink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${p['area'] ?? ''}${(p['pitch_name'] ?? '') != '' ? ' · ${p['pitch_name']}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _when(s, p['starts_at'], p['start_time']),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).hintColor,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      for (final x in pos)
                                        Chip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            s.t('pos_$x'),
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          s.t('sk_${p['skill']}'),
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                      if ('${p['visibility']}' != 'public')
                                        Chip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            s.t('vis_${p['visibility']}'),
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if ('${p['note'] ?? ''}'.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        '${p['note']}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  if ('${p['my_status'] ?? ''}'.isNotEmpty &&
                                      p['my_status'] != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        s.t('req_${p['my_status']}'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: accentOn(context),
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

class CreateNeedScreen extends StatefulWidget {
  const CreateNeedScreen({super.key});
  @override
  State<CreateNeedScreen> createState() => _CreateNeedScreenState();
}

class _CreateNeedScreenState extends State<CreateNeedScreen> {
  DateTime day = DateTime.now().add(const Duration(days: 1));
  TimeOfDay time = const TimeOfDay(hour: 20, minute: 0);
  final area = TextEditingController();
  final note = TextEditingController();
  final pitch = TextEditingController();
  final Set<String> positions = {'def', 'mid'};
  String skill = 'any';
  String visibility = 'public';
  int spots = 3;
  int minutes = 90;
  bool busy = false;

  Future<void> save() async {
    final s = context.read<AppState>();
    if (area.text.trim().isEmpty) {
      toast(context, s.t('area_required'), kind: ToastKind.error);
      return;
    }
    setState(() => busy = true);
    try {
      await s.api.createNeedPost({
        'play_date': _d(day),
        'start_time':
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        'minutes': minutes,
        'spots': spots,
        'positions': positions.toList(),
        'skill': skill,
        'visibility': visibility,
        'area': area.text.trim(),
        'note': note.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('new_need'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          14,
          14,
          14,
          14 + MediaQuery.of(context).padding.bottom,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('date'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final r = await showDatePicker(
                              context: context,
                              initialDate: day,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 60),
                              ),
                              builder: _pickerSurface,
                            );
                            if (r != null) setState(() => day = r);
                          },
                          child: Text(
                            '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final r = await showTimePicker(
                              context: context,
                              initialTime: time,
                              builder: _pickerSurface,
                            );
                            if (r != null) setState(() => time = r);
                          },
                          child: Text(hm12(time.hour, time.minute)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: area,
                    decoration: InputDecoration(labelText: s.t('area')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pitch,
                    decoration: InputDecoration(
                      labelText: s.t('pitch_optional'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t('positions'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in _posKeys)
                        FilterChip(
                          label: Text(s.t('pos_$p')),
                          selected: positions.contains(p),
                          onSelected: (v) => setState(
                            () => v ? positions.add(p) : positions.remove(p),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t('skill'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in _skillKeys)
                        ChoiceChip(
                          label: Text(s.t('sk_$k')),
                          selected: skill == k,
                          onSelected: (_) => setState(() => skill = k),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        s.t('spots'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: spots > 1
                            ? () => setState(() => spots--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$spots',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        onPressed: spots < 22
                            ? () => setState(() => spots++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        s.t('minutes'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      for (final m in [60, 90, 120])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: ChoiceChip(
                            label: Text('$m'),
                            selected: minutes == m,
                            onSelected: (_) => setState(() => minutes = m),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t('visibility'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in ['public', 'friends', 'invite'])
                        ChoiceChip(
                          label: Text(s.t('vis_$v')),
                          selected: visibility == v,
                          onSelected: (_) => setState(() => visibility = v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: note,
                    maxLength: 200,
                    decoration: InputDecoration(labelText: s.t('note_opt')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : save,
            child: busy
                ? const BlockWait(size: 20, color: kOnWhite)
                : Text(s.t('create')),
          ),
        ],
      ),
    );
  }
}

class NeedPostScreen extends StatefulWidget {
  final int id;
  const NeedPostScreen({super.key, required this.id});
  @override
  State<NeedPostScreen> createState() => _NeedPostScreenState();
}

class _NeedPostScreenState extends State<NeedPostScreen> {
  Map<String, dynamic>? p;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.needDetail(widget.id);
      if (mounted) setState(() => p = r);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _ask() async {
    final s = context.read<AppState>();
    final ctrl = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: s.t('join_request'),
      child: TextField(
        controller: ctrl,
        maxLength: 200,
        decoration: InputDecoration(hintText: s.t('req_msg')),
      ),
      okLabel: s.t('join_request'),
    );
    if (ok != true) return;
    try {
      await s.api.requestJoin(widget.id, ctrl.text.trim());
      if (mounted) {
        toast(context, s.t('request_sent'), kind: ToastKind.done);
        load();
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = p;
    if (d == null)
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: DairaLoader()),
      );
    final mine = d['mine'] == true;
    final taken = (d['taken'] ?? 0) as int, spots = (d['spots'] ?? 0) as int;
    final left = spots - taken;
    final pos = (d['positions'] as List?)?.cast<String>() ?? const <String>[];
    final reqs = (d['requests'] as List?)?.cast<Map>() ?? const [];
    final myReq = d['my_request'] is Map
        ? Map<String, dynamic>.from(d['my_request'] as Map)
        : null;
    final myStatus = myReq?['status'];
    final closed = '${d['status']}' != 'open';
    return Scaffold(
      appBar: AppBar(title: Text(s.t('need_player'))),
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
                        Avatar(
                          photo: d['creator_photo'],
                          name: '${d['creator_name'] ?? ''}',
                          size: 40,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d['creator_name'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                s.t('sent_by'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (left > 0 && !closed ? kSlate : kPink)
                                .withOpacity(0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            closed
                                ? s.t('closed')
                                : (left > 0
                                      ? '$left ${s.t('spots_left')}'
                                      : s.t('post_full')),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: left > 0 && !closed ? kSlate : kPink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${d['area'] ?? ''}${(d['pitch_name'] ?? '') != '' ? ' · ${d['pitch_name']}' : ''}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_when(s, d['starts_at'], d['start_time'])} · ${d['minutes']} ${s.lang == 'ar' ? T('minutes') : 'min'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final x in pos)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              s.t('pos_$x'),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            s.t('sk_${d['skill']}'),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            s.t('vis_${d['visibility']}'),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    if ('${d['note'] ?? ''}'.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '${d['note']}',
                          style: const TextStyle(height: 1.45),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      '$taken ${s.t('taken_n')} · $spots ${s.t('spots')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (!mine && !closed) ...[
              if (myStatus == null)
                FilledButton(onPressed: _ask, child: Text(s.t('join_request'))),
              if (myStatus == 'pending' || myStatus == 'accepted') ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          myStatus == 'accepted'
                              ? Icons.check_circle
                              : Icons.hourglass_bottom,
                          color: myStatus == 'accepted'
                              ? kSlate
                              : const Color(0xFFFFB020),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.t('req_$myStatus'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await s.api.leaveNeed(widget.id);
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
                                toast(context, s.err(e), kind: ToastKind.error);
                            }
                          },
                          child: Text(s.t('leave_post')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (myStatus == 'declined')
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(s.t('req_declined')),
                  ),
                ),
            ],
            if (mine) ...[
              Text(
                '${s.t('requests')} (${reqs.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (reqs.isEmpty)
                Text(
                  s.t('no_news'),
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
              for (final r in reqs)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Avatar(
                          photo: r['photo'],
                          name: '${r['name'] ?? ''}',
                          size: 34,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r['name'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if ('${r['message'] ?? ''}'.isNotEmpty)
                                Text(
                                  '${r['message']}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).hintColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if ('${r['status']}' == 'pending') ...[
                          IconButton(
                            icon: Icon(
                              Icons.check_circle,
                              color: accentOn(context),
                            ),
                            onPressed: () async {
                              try {
                                await s.api.respondNeed(
                                  (r['id'] as num).toInt(),
                                  true,
                                );
                                if (mounted) load();
                              } catch (e) {
                                if (mounted)
                                  toast(
                                    context,
                                    s.err(e),
                                    kind: ToastKind.error,
                                  );
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: kPink),
                            onPressed: () async {
                              try {
                                await s.api.respondNeed(
                                  (r['id'] as num).toInt(),
                                  false,
                                );
                                if (mounted) load();
                              } catch (e) {
                                if (mounted)
                                  toast(
                                    context,
                                    s.err(e),
                                    kind: ToastKind.error,
                                  );
                              }
                            },
                          ),
                        ] else
                          Text(
                            s.t('req_${r['status']}'),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  if (!await confirmDialog(context, s, s.t('confirm'))) return;
                  try {
                    await s.api.closeNeed(widget.id);
                    if (mounted) {
                      toast(context, s.t('saved'), kind: ToastKind.done);
                      load();
                    }
                  } catch (e) {
                    if (mounted)
                      toast(context, s.err(e), kind: ToastKind.error);
                  }
                },
                child: Text(s.t('close_post')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class MyNeedRequestsScreen extends StatefulWidget {
  const MyNeedRequestsScreen({super.key});
  @override
  State<MyNeedRequestsScreen> createState() => _MyNeedRequestsScreenState();
}

class _MyNeedRequestsScreenState extends State<MyNeedRequestsScreen> {
  List<Map<String, dynamic>>? list;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myNeedRequests();
      if (mounted)
        setState(() {
          list = r;
          failed = false;
        });
    } catch (e) {
      if (mounted) {
        setState(() => failed = true);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_requests'))),
      body: RefreshIndicator(
        onRefresh: load,
        child: (failed && (list == null || list!.isEmpty))
            ? ListView(
                children: [
                  SizedBox(
                    height: 380,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off,
                              size: 64,
                              color: (gGlass.value ? Colors.white : kPrimary)
                                  .withOpacity(0.6),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.t('error_generic'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              onPressed: load,
                              child: Text(s.t('retry')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : list == null
            ? const Center(child: DairaLoader())
            : list!.isEmpty
            ? ListView(
                children: [
                  SizedBox(
                    height: 380,
                    child: EmptyState(
                      Icons.assignment_outlined,
                      s.t('no_need'),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: list!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final r = list![i];
                  final st = '${r['status']}';
                  final color = st == 'accepted'
                      ? kSlate
                      : st == 'declined'
                      ? kPink
                      : st == 'cancelled'
                      ? Theme.of(context).hintColor
                      : const Color(0xFFFFB020);
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NeedPostScreen(
                              id: (r['post_id'] as num).toInt(),
                            ),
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
                                Expanded(
                                  child: Text(
                                    '${r['creator_name'] ?? ''}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    s.t('req_$st'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${r['area'] ?? ''} · ${_when(s, r['starts_at'], r['start_time'])}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context).hintColor,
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
    );
  }
}

/// منتقي التاريخ والوقت بتاع Material مش زجاج: بيدّي خلفية صلبة عشان يفضل مقروء
/// في وضع الزجاج (الحوارات العادية بتاخد الزجاج من showGlassDialog).
Widget _pickerSurface(BuildContext context, Widget? child) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return Theme(
    data: Theme.of(context).copyWith(
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF14171F) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
    ),
    child: child!,
  );
}
