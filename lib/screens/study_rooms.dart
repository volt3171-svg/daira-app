import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';
import 'voice_live.dart';
import '../glass_theme.dart';

/// رسالة خطأ مفهومة لأخطاء الغرف.
String roomErr(AppState s, Object e) {
  final m = '$e';
  if (m.contains('bad_name')) return s.t('room_bad_name');
  if (m.contains('too_many_rooms')) return s.t('room_too_many');
  if (m.contains('bad_code')) return s.t('room_bad_code');
  if (m.contains('bad_goal')) return s.t('room_bad_goal');
  if (m.contains('not_found')) return s.t('room_closed');
  if (m.contains('not_member')) return s.t('room_closed');
  if (m.contains('forbidden')) return s.t('room_delete_owner');
  return s.err(e);
}

/// مدة بالثواني بشكل قصير: ١س ٥د / ١٢د.
String durShort(int secs, AppState s) {
  if (secs < 60) return '0 ${s.t('room_min')}';
  final h = secs ~/ 3600, m = (secs % 3600) ~/ 60;
  if (h == 0) return '$m ${s.t('room_min')}';
  return '$h ${s.t('room_hour_short')} $m ${s.t('room_min')}';
}

/// «ساعة واحدة» / «ساعتين» / «٤ ساعات» / «١٢ ساعة».
String goalLabel(int hours, AppState s) {
  if (hours == 1) return s.t('room_goal_h1');
  if (hours == 2) return s.t('room_goal_h2');
  if (hours <= 10) return TP('room_goal_hn', {'n': hours});
  return TP('room_goal_n', {'n': hours});
}

/// ساعة التايمر: 00:13 أو 1:02:03.
String clockSecs(int secs) {
  final h = secs ~/ 3600, m = (secs % 3600) ~/ 60, x = secs % 60;
  String p(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${p(m)}:${p(x)}' : '${p(m)}:${p(x)}';
}

/// قايمة الغرف المفتوحة + الدخول بكود.
class StudyRoomsScreen extends StatefulWidget {
  const StudyRoomsScreen({super.key});
  @override
  State<StudyRoomsScreen> createState() => _StudyRoomsScreenState();
}

class _StudyRoomsScreenState extends State<StudyRoomsScreen> {
  List<Map<String, dynamic>>? rooms;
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
      final r = await s.api.studyRooms();
      if (mounted) setState(() => rooms = r);
    } catch (e) {
      if (mounted) {
        setState(() => rooms ??= []);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _create() async {
    final s = context.read<AppState>();
    final made = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const StudyRoomFormScreen()),
    );
    if (!mounted || made == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            StudyRoomScreen(roomId: (made['id'] as num).toInt(), initial: made),
      ),
    );
    if (mounted) load();
  }

  Future<void> _joinByCode() async {
    final s = context.read<AppState>();
    final code = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: s.t('room_join_code'),
      child: TextField(
        controller: code,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(hintText: s.t('room_join_code_hint')),
      ),
      okLabel: s.t('room_join'),
    );
    if (ok != true || !mounted) return;
    try {
      final room = await s.api.studyRoomJoinCode(code.text.trim());
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyRoomScreen(
            roomId: (room['id'] as num).toInt(),
            initial: room,
          ),
        ),
      );
      if (mounted) load();
    } catch (e) {
      if (mounted) toast(context, roomErr(s, e), kind: ToastKind.error);
    }
  }

  Future<void> _open(Map<String, dynamic> room) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            StudyRoomScreen(roomId: (room['id'] as num).toInt(), initial: room),
      ),
    );
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final list = rooms;
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: Text(s.t('rooms_title')),
        actions: [
          IconButton(
            tooltip: s.t('room_join_code'),
            icon: const Icon(Icons.vpn_key_outlined),
            onPressed: _joinByCode,
          ),
          IconButton(
            tooltip: s.t('study_refresh'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: busy ? null : load,
          ),
        ],
      ),
      floatingActionButton: GlassPillButton(
        onTap: _create,
        icon: Icons.add_rounded,
        label: s.t('room_new'),
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, kTabBarListPad),
          children: [
            if (list == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: DairaLoader(size: 44)),
              )
            else if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    s.t('rooms_none'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.hintColor, height: 1.6),
                  ),
                ),
              )
            else
              for (final r in list) _roomCard(context, s, r),
            const SizedBox(height: 10),
            Text(
              s.t('room_hint'),
              style: TextStyle(fontSize: 11, height: 1.6, color: t.hintColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roomCard(BuildContext context, AppState s, Map<String, dynamic> r) {
    final t = Theme.of(context);
    final count = (r['count'] as num?)?.toInt() ?? 0;
    final studying = (r['studying'] as num?)?.toInt() ?? 0;
    final subject = '${r['subject'] ?? ''}'.trim();
    final priv = '${r['visibility'] ?? 'public'}' == 'private';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(r),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${r['name'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: (priv ? kAmber : accentNow).withValues(
                        alpha: 0.16,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          priv
                              ? Icons.lock_outline_rounded
                              : Icons.public_rounded,
                          size: 11,
                          color: priv ? kAmber : accentNow,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          priv
                              ? s.t('room_vis_private')
                              : s.t('room_vis_public'),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: priv ? kAmber : accentNow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (subject.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    subject,
                    style: TextStyle(fontSize: 12, color: t.hintColor),
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.groups_rounded,
                    size: 16,
                    color: accentOn(context),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$count ${s.t('room_inside')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.menu_book_rounded, size: 16, color: kAmber),
                  const SizedBox(width: 4),
                  Text(
                    '$studying ${s.t('room_studying')}',
                    style: TextStyle(fontSize: 12, color: t.hintColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شاشة «اعمل غرفة»: الاسم، المادة، الغرفة لمين، وهدف الغرفة.
class StudyRoomFormScreen extends StatefulWidget {
  const StudyRoomFormScreen({super.key});
  @override
  State<StudyRoomFormScreen> createState() => _StudyRoomFormScreenState();
}

class _StudyRoomFormScreenState extends State<StudyRoomFormScreen> {
  final name = TextEditingController();
  final subject = TextEditingController();
  String vis = 'public';
  int goalHours = 2;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    subject.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = context.read<AppState>();
    if (name.text.trim().length < 2) {
      toast(context, s.t('room_bad_name'), kind: ToastKind.error);
      return;
    }
    setState(() => busy = true);
    try {
      final r = await s.api.studyRoomCreate(
        name.text.trim(),
        subject.text.trim(),
        visibility: vis,
        goalMinutes: goalHours * 60,
      );
      if (!mounted) return;
      Navigator.pop(context, r);
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, roomErr(s, e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('room_new'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TextField(
            controller: name,
            maxLength: 60,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: s.t('room_name'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: subject,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: s.t('room_subject'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 24),
          Text(
            s.t('room_vis'),
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _visCard(
            context,
            s,
            'public',
            Icons.public_rounded,
            s.t('room_vis_public'),
            s.t('room_vis_public_line'),
          ),
          const SizedBox(height: 8),
          _visCard(
            context,
            s,
            'private',
            Icons.lock_outline_rounded,
            s.t('room_vis_private'),
            s.t('room_vis_private_line'),
          ),
          const SizedBox(height: 24),
          Text(
            s.t('room_goal'),
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final h in [1, 2, 4, 6, 10])
                ChoiceChip(
                  label: Text(goalLabel(h, s)),
                  selected: goalHours == h,
                  onSelected: (_) => setState(() => goalHours = h),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              s.t('room_goal_line'),
              style: TextStyle(fontSize: 11.5, height: 1.6, color: t.hintColor),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: t.cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.dividerColor),
            ),
            child: Row(
              children: [
                Icon(
                  vis == 'public'
                      ? Icons.public_rounded
                      : Icons.lock_outline_rounded,
                  size: 18,
                  color: accentOn(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    TP('room_summary', {
                      'v': vis == 'public'
                          ? s.t('room_vis_public')
                          : s.t('room_vis_private'),
                      'g': goalLabel(goalHours, s),
                    }),
                    style: const TextStyle(fontSize: 12.5, height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: Text(s.t('cancel')),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(busy ? '...' : s.t('room_create')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _visCard(
    BuildContext context,
    AppState s,
    String value,
    IconData icon,
    String title,
    String line,
  ) {
    final t = Theme.of(context);
    final on = vis == value;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => vis = value),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: on
              ? accentOn(context).withValues(alpha: 0.10)
              : t.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? accentNow : t.dividerColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: on ? accentNow : t.hintColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    line,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.5,
                      color: t.hintColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              on
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: on ? accentNow : t.hintColor,
            ),
          ],
        ),
      ),
    );
  }
}

/// جوه الغرفة: تايمر مشترك، وقت كل واحد، هدف الغرفة، وملاحظات.
class StudyRoomScreen extends StatefulWidget {
  final int roomId;
  final Map<String, dynamic>? initial;
  const StudyRoomScreen({super.key, required this.roomId, this.initial});
  @override
  State<StudyRoomScreen> createState() => _StudyRoomScreenState();
}

class _StudyRoomScreenState extends State<StudyRoomScreen> {
  Map<String, dynamic>? room;
  Timer? ping;
  Timer? tick;
  bool busy = false;
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    room = widget.initial;
    _join();
    // ٢٠ ثانية: عشان لو صاحب الغرفة مسحها، الأعضاء يطلعوا بسرعة برسالة واضحة.
    ping = Timer.periodic(const Duration(seconds: 20), (_) => _ping());
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && room?['focus_started_at'] != null) setState(() {});
    });
  }

  @override
  void dispose() {
    ping?.cancel();
    tick?.cancel();
    note.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.studyRoomJoin(widget.roomId);
      if (mounted) setState(() => room = r);
    } catch (e) {
      if (mounted) toast(context, roomErr(s, e), kind: ToastKind.error);
    }
  }

  Future<void> _ping() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.studyRoomPing(widget.roomId);
      // الغرفة اتقفلت أو اتمسحت من صاحبها: نطلّع العضو برسالة واضحة.
      if (r['active'] == false) {
        if (!mounted) return;
        toast(context, s.t('room_deleted'), kind: ToastKind.error);
        Navigator.pop(context, true);
        return;
      }
      if (mounted) setState(() => room = r);
    } catch (_) {}
  }

  Future<void> _focus(bool on) async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final r = await s.api.studyRoomFocus(widget.roomId, on);
      if (mounted)
        setState(() {
          room = r;
          busy = false;
        });
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, roomErr(s, e), kind: ToastKind.error);
      }
    }
  }

  Future<void> _addNote() async {
    final s = context.read<AppState>();
    final body = note.text.trim();
    if (body.isEmpty) return;
    try {
      final r = await s.api.studyRoomNoteAdd(widget.roomId, body);
      if (mounted) {
        note.clear();
        setState(() => room = r);
      }
    } catch (e) {
      if (mounted) toast(context, roomErr(s, e), kind: ToastKind.error);
    }
  }

  Future<void> _leave() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      await s.api.studyRoomLeave(widget.roomId);
      if (!mounted) return;
      toast(context, s.t('room_left'), kind: ToastKind.done);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, roomErr(s, e), kind: ToastKind.error);
      }
    }
  }

  /// حذف الغرفة: لصاحبها بس، وبعد تأكيد بنفس ستايل ديالوجات التطبيق.
  Future<void> _delete() async {
    final s = context.read<AppState>();
    if (room?['owner'] != true) {
      toast(context, s.t('room_delete_owner'), kind: ToastKind.error);
      return;
    }
    final ok = await confirmDialog(
      context,
      s,
      s.t('room_delete_q'),
      body: s.t('room_delete_body'),
      okLabel: s.t('room_delete'),
      danger: true,
    );
    if (ok != true) return;
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await s.api.studyRoomDelete(widget.roomId);
      if (!mounted) return;
      toast(context, s.t('room_deleted'), kind: ToastKind.done);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, roomErr(s, e), kind: ToastKind.error);
      }
    }
  }

  /// ثواني التايمر المشترك: من الساعة اللي في السيرفر، وبتزيد محليًا كل ثانية.
  int get _focusSecs {
    final started = room?['focus_started_at'];
    final base = (room?['focus_secs'] as num?)?.toInt() ?? 0;
    if (started == null) return base;
    final at = DateTime.tryParse('$started');
    if (at == null) return base;
    final diff = DateTime.now().toUtc().difference(at.toUtc()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final r = room;
    final running = r?['focus_started_at'] != null;
    final count = (r?['count'] as num?)?.toInt() ?? 0;
    final studying = (r?['studying'] as num?)?.toInt() ?? 0;
    final secs = _focusSecs;
    final total = (r?['secs'] as num?)?.toInt() ?? 0;
    final goalMin = (r?['goal_minutes'] as num?)?.toInt() ?? 600;
    final members = (r?['members'] as List?)?.cast<Map>() ?? const [];
    final notes = (r?['notes'] as List?)?.cast<Map>() ?? const [];
    final code = '${r?['invite_code'] ?? ''}'.trim();
    final isOwner = r?['owner'] == true;
    final progress = goalMin <= 0
        ? 0.0
        : (total / (goalMin * 60)).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${r?['name'] ?? s.t('rooms_title')}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: s.t('room_voice'),
            icon: const Icon(Icons.mic_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VoiceLiveScreen(
                  roomId: widget.roomId,
                  title: '${r?['name'] ?? ''}',
                ),
              ),
            ),
          ),
          if (isOwner)
            IconButton(
              tooltip: s.t('room_delete'),
              icon: Icon(Icons.delete_outline_rounded, color: t.colorScheme.error),
              onPressed: busy ? null : _delete,
            ),
          IconButton(
            tooltip: s.t('room_leave'),
            icon: const Icon(Icons.logout_rounded),
            onPressed: busy ? null : _leave,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
        children: [
          Row(
            children: [
              Icon(Icons.groups_rounded, size: 16, color: accentOn(context)),
              const SizedBox(width: 4),
              Text(
                '$count ${s.t('room_inside')}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.menu_book_rounded, size: 16, color: kAmber),
              const SizedBox(width: 4),
              Text(
                '$studying ${s.t('room_studying')}',
                style: TextStyle(fontSize: 12.5, color: t.hintColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                children: [
                  Text(
                    s.t('room_timer'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    clockSecs(secs),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: running ? accentNow : kCream,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t('room_timer_line'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: t.hintColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: busy ? null : () => _focus(!running),
                      icon: Icon(
                        running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 20,
                      ),
                      label: Text(
                        running ? s.t('room_stop') : s.t('room_start'),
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        s.t('room_goal'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        TP('room_goal_progress', {
                          'a': durShort(total, s),
                          'b': goalLabel((goalMin / 60).round(), s),
                        }),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: t.hintColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: t.dividerColor,
                      color: accentOn(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isOwner && code.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('room_code'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          code,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                            color: accentOn(context),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        toast(context, s.t('copied'), kind: ToastKind.done);
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(s.t('copy_code')),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            s.t('room_members'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (members.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  s.t('room_alone'),
                  style: TextStyle(color: t.hintColor),
                ),
              ),
            )
          else
            for (final m in members)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accentOn(context).withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      size: 18,
                      color: accentOn(context),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${m['name'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (m['me'] == true) ...[
                        const SizedBox(width: 6),
                        Text(
                          s.t('room_me'),
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.2,
                            color: t.hintColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (m['focusing'] == true)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(Icons.circle, size: 8, color: accentNow),
                        ),
                      Text(
                        durShort((m['secs'] as num?)?.toInt() ?? 0, s),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 18),
          Text(
            s.t('room_notes'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: note,
                          maxLength: 500,
                          decoration: InputDecoration(
                            hintText: s.t('room_note_hint'),
                            counterText: '',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassCircleButton(
                        icon: Icons.send_rounded,
                        size: 40,
                        iconSize: 18,
                        onTap: _addNote,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (notes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        s.t('room_note_none'),
                        style: TextStyle(fontSize: 12, color: t.hintColor),
                      ),
                    )
                  else
                    for (final n in notes)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    '${n['name'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                      color: accentOn(context),
                                    ),
                                  ),
                                ),
                                if (n['me'] == true) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    s.t('room_me'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      height: 1.2,
                                      color: t.hintColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${n['body'] ?? ''}',
                              style:
                                  (Theme.of(context).textTheme.bodyMedium ??
                                          const TextStyle())
                                      .copyWith(fontSize: 13, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.t('room_hint'),
            style: TextStyle(fontSize: 11, height: 1.6, color: t.hintColor),
          ),
        ],
      ),
    );
  }
}
