import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';
import 'spots.dart';
import 'study.dart';
import 'challenges.dart';
import 'ai.dart';
import 'study_rooms.dart';

/// المذاكرة: تايمر على شكل دايرا، إحصائيات النهاردة وآخر ٧ أيام، مساعد المذاكرة، وأماكن المذاكرة.
class StudyTab extends StatefulWidget {
  const StudyTab({super.key});
  @override
  State<StudyTab> createState() => _StudyTabState();
}

class _StudyTabState extends State<StudyTab> {
  Map<String, dynamic>? running;
  List<Map<String, dynamic>>? spots;
  int today = 0, week = 0, sessions = 0;
  Map<String, dynamic>? rank;
  bool busy = false;
  int elapsed = 0;
  Timer? tick;

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { tick?.cancel(); super.dispose(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final st = await s.api.studyStats();
      final r = st['running'] as Map?;
      final sp = await s.api.spots();
      Map<String, dynamic>? rk;
      try { rk = await s.api.studyLeaderboard('all'); } catch (_) {}
      final now = DateTime.now();
      var n = 0;
      for (final x in (st['recent'] as List? ?? const [])) {
        final d = DateTime.tryParse('${(x as Map)['started_at']}')?.toLocal();
        if (d != null && d.year == now.year && d.month == now.month && d.day == now.day) n++;
      }
      if (!mounted) return;
      setState(() {
        running = r == null ? null : Map<String, dynamic>.from(r);
        elapsed = (r?['seconds'] as num?)?.toInt() ?? 0;
        today = (st['today_minutes'] as num?)?.toInt() ?? 0;
        week = (st['week_minutes'] as num?)?.toInt() ?? 0;
        sessions = n;
        spots = sp;
        rank = rk;
      });
      if (running != null) _startTick(); else tick?.cancel();
    } catch (_) {
      if (mounted) setState(() => spots ??= []);
    }
  }

  void _startTick() {
    tick?.cancel();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || running == null) return;
      final started = DateTime.tryParse('${running!['started_at']}')?.toLocal();
      if (started != null) setState(() => elapsed = DateTime.now().difference(started).inSeconds);
    });
  }

  Future<void> _toggle() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      if (running == null) { await s.api.studyStart(); } else {
        final r = await s.api.studyStop();
        if (mounted && '${r['status']}' == 'saved') toast(context, s.t('study_saved'), kind: ToastKind.done);
      }
      await load();
    } catch (e) { if (mounted) toast(context, s.err(e), kind: ToastKind.error); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    load();
  }

  @override
  Widget build(BuildContext context) => StudyView(
    running: running != null,
    elapsed: elapsed,
    todayMinutes: today,
    weekMinutes: week,
    sessionsToday: sessions,
    spots: spots,
    busy: busy,
    onToggle: _toggle,
    onRefresh: load,
    onHistory: () => _go(const StudyTimerScreen()),
    onChallenges: () => _go(const ChallengesScreen()),
    onSpots: () => _go(const StudySpotsScreen()),
    onAssistant: () => _go(const AiScreen()),
    onRooms: () => _go(const StudyRoomsScreen()),
    onOpenSpot: (p) => _go(SpotScreen(id: (p['id'] as num).toInt())),
    rank: rank,
  );
}

/// شكل شاشة المذاكرة. البيانات جاية من بره عشان تنعرض في الاختبارات كمان.
class StudyView extends StatelessWidget {
  final bool running;
  final int elapsed;
  final int todayMinutes;
  final int weekMinutes;
  final int sessionsToday;
  final List<Map<String, dynamic>>? spots;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onRefresh;
  final VoidCallback onHistory;
  final VoidCallback onChallenges;
  final VoidCallback onSpots;
  final VoidCallback onAssistant;
  final VoidCallback onRooms;
  final ValueChanged<Map<String, dynamic>> onOpenSpot;
  final Map<String, dynamic>? rank;
  const StudyView({super.key, required this.running, required this.elapsed, required this.todayMinutes,
    required this.weekMinutes, required this.sessionsToday, required this.spots, required this.busy,
    required this.onToggle, required this.onRefresh, required this.onHistory, required this.onChallenges,
    required this.onSpots, required this.onAssistant, required this.onOpenSpot, required this.onRooms, this.rank});

  String get _clock {
    final h = elapsed ~/ 3600, m = (elapsed % 3600) ~/ 60, sec = elapsed % 60;
    String p(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${p(h)}:${p(m)}:${p(sec)}' : '${p(m)}:${p(sec)}';
  }

  /// الدايرا بتلف كل ساعة كاملة لأن مفيش مدة جلسة متفق عليها في السيرفر.
  double get _ringFraction => running ? (elapsed % 3600) / 3600.0 : 0.0;

  String _dur(int m, AppState s) {
    if (m <= 0) return '0 ${s.t('study_min')}';
    if (m < 60) return '$m ${s.t('study_min')}';
    final h = m ~/ 60, r = m % 60;
    if (r == 0) return h == 1 ? '1 ${s.t('study_hour')}' : '$h ${s.t('study_hours')}';
    return '$h ${h == 1 ? s.t('study_hour') : s.t('study_hours')} $r ${s.t('study_min')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final list = spots;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent, title: Text(s.t('study')), actions: [
        IconButton(tooltip: s.t('study_spots'), icon: const Icon(Icons.place_outlined), onPressed: onSpots),
        IconButton(tooltip: s.t('challenges'), icon: const Icon(Icons.emoji_events_outlined), onPressed: onChallenges),
      ]),
      body: RefreshIndicator(onRefresh: () async => onRefresh(), child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, kTabBarListPad), children: [
        const SizedBox(height: 6),
        if (rank != null) RankCard(rank: rank!),
        const SizedBox(height: 14),
        InkWell(borderRadius: BorderRadius.circular(18), onTap: onRooms, child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: t.cardTheme.color, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: accentOn(context).withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.groups_rounded, color: accentOn(context), size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('rooms_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(s.t('rooms_line'), style: TextStyle(fontSize: 11.5, color: t.hintColor)),
            ])),
            Icon(Icons.chevron_left_rounded, color: accentOn(context)),
          ]))),
        const SizedBox(height: 20),
        Row(children: [
          Text(s.t('study_spots'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          const Spacer(),
          InkWell(onTap: onSpots, child: Row(children: [
            Text(s.t('all'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: accentOn(context))),
            Icon(Icons.chevron_left_rounded, size: 18, color: accentOn(context)),
          ])),
        ]),
        const SizedBox(height: 10),
        if (list == null) const Padding(padding: EdgeInsets.symmetric(vertical: 26), child: Center(child: DairaLoader(size: 44)))
        else if (list.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 20),
          child: Center(child: Text(s.t('no_spots'), style: TextStyle(color: t.hintColor))))
        else for (final p in list.take(6)) Padding(padding: const EdgeInsets.only(bottom: 10), child: _spotCard(context, s, p)),
      ])),
    );
  }

  Widget _roundBtn(BuildContext context, {required IconData icon, required VoidCallback onTap, required String tooltip}) => IconButton(
    tooltip: tooltip, onPressed: onTap, icon: Icon(icon, size: 24),
    style: IconButton.styleFrom(
      backgroundColor: Theme.of(context).cardTheme.color,
      fixedSize: const Size(58, 58),
      shape: const CircleBorder(side: BorderSide(color: Color(0x22FFFFFF))),
    ));

  /// زر التشغيل/الإيقاف: دايرا ٧٢، وتوهج ناعم متساوي حوالين الدايرا من كل ناحية.
  Widget _bigBtn(AppState s) => Container(
    width: 72, height: 72,
    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
      BoxShadow(color: accentNow.withValues(alpha: 0.22), blurRadius: 30),
    ]),
    child: FilledButton(
      onPressed: busy ? null : onToggle,
      style: FilledButton.styleFrom(
        backgroundColor: accentNow,
        foregroundColor: const Color(0xFF0E1119),
        shape: const CircleBorder(),
        padding: EdgeInsets.zero,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      child: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 34)));


  /// رقم الوحدة والوحدة على سطر واحد: الرقم كبير والوحدة صغيرة، ولو طال بيتصغر لحد ما يدخل.
  Widget _stat(BuildContext context, AppState s, int minutes, String label) {
    final t = Theme.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 26, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.center,
        child: Text.rich(_durSpan(minutes, s, t), maxLines: 1, textAlign: TextAlign.center))),
      const SizedBox(height: 4),
      Text(label, maxLines: 1, style: TextStyle(fontSize: 12, color: t.hintColor)),
    ]);
  }

  TextSpan _durSpan(int m, AppState s, ThemeData t) {
    const num = TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.15);
    final unit = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.15, color: t.hintColor);
    TextSpan u(String word) => TextSpan(text: ' $word', style: unit);
    if (m <= 0) return TextSpan(children: [const TextSpan(text: '0', style: num), u(s.t('study_min'))]);
    if (m < 60) return TextSpan(children: [TextSpan(text: '$m', style: num), u(s.t('study_min'))]);
    final h = m ~/ 60, r = m % 60;
    return TextSpan(children: [
      TextSpan(text: '$h', style: num),
      u(h == 1 ? s.t('study_hour') : s.t('study_hours')),
      if (r > 0) TextSpan(children: [const TextSpan(text: '  '), TextSpan(text: '$r', style: num), u(s.t('study_min'))]),
    ]);
  }

  Widget _assistantCard(BuildContext context, AppState s) {
    final t = Theme.of(context);
    return InkWell(borderRadius: BorderRadius.circular(18), onTap: onAssistant, child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: accentOn(context).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentOn(context).withValues(alpha: 0.55)),
      ),
      child: Row(children: [
        const Icon(Icons.chevron_left_rounded, size: 20),
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(s.t('study_assistant'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(s.t('study_assistant_line'), style: TextStyle(fontSize: 11.5, color: t.hintColor)),
        ]),
        const SizedBox(width: 10),
        Container(width: 42, height: 42, decoration: BoxDecoration(
          shape: BoxShape.circle, border: Border.all(color: accentOn(context).withValues(alpha: 0.6))),
          child: const Icon(Icons.auto_awesome_rounded, color: kPink, size: 20)),
      ]),
    ));
  }

  Widget _spotCard(BuildContext context, AppState s, Map<String, dynamic> p) {
    final t = Theme.of(context);
    return Card(child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 10, 12), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${p['name']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text('${p['area'] ?? ''}${(p['city'] ?? '') != '' ? ' · ${p['city']}' : ''}',
          style: TextStyle(fontSize: 12, color: t.hintColor), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        Row(children: [
          if (p['wifi'] == true) _tag(s.t('f_wifi'), Icons.wifi_rounded, accentNow),
          if (p['power'] == true) _tag(s.t('f_power'), Icons.power_rounded, kPrimary),
          if (p['noise'] == 'quiet') _tag(s.t('f_quiet'), Icons.volume_off_rounded, kPink),
        ]),
      ])),
      const SizedBox(width: 8),
      TextButton(onPressed: () => onOpenSpot(p),
        style: TextButton.styleFrom(backgroundColor: accentOn(context).withValues(alpha: 0.16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
        child: Text(s.t('study_open'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accentOn(context)))),
    ])));
  }

  Widget _tag(String label, IconData icon, Color c) => Container(
    margin: const EdgeInsets.only(left: 6),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 11, color: c), const SizedBox(width: 3),
      Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c)),
    ]));
}

/// دايرا التايمر: قوس نعناعي بيتحرك مع الوقت ونقطة في آخره.
class _RingPainter extends CustomPainter {
  final double fraction;
  final Color track, fill, dot;
  _RingPainter({required this.fraction, required this.track, required this.fill, required this.dot});

  @override
  void paint(Canvas c, Size size) {
    const stroke = 9.0;
    final center = size.center(Offset.zero);
    final r = (size.shortestSide - stroke) / 2;
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round;
    c.drawCircle(center, r, p..color = track);
    final sweep = 2 * math.pi * fraction.clamp(0.0, 1.0);
    if (sweep > 0.02) {
      final rect = Rect.fromCircle(center: center, radius: r);
      c.drawArc(rect, -math.pi / 2, sweep, false, p..color = fill);
      final a = -math.pi / 2 + sweep;
      c.drawCircle(center + Offset(math.cos(a) * r, math.sin(a) * r), stroke * 0.9, Paint()..color = dot);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.fraction != fraction || old.fill != fill || old.track != track;
}


/// ترتيب الأسبوع في منطقة المستخدم: أعلى ٣ في الكارت، والباقي في شاشة لوحده.
class RankCard extends StatelessWidget {
  const RankCard({super.key, required this.rank});
  final Map<String, dynamic> rank;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final rows = (rank['rows'] as List? ?? const []).cast<Map>();
    final top = rows.take(3).toList();
    return Card(clipBehavior: Clip.antiAlias, margin: const EdgeInsets.only(bottom: 12),
      child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.emoji_events_rounded, size: 18, color: kPaidGold)),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('study_rank'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(s.t('lb_note'), maxLines: 2, softWrap: true,
                style: TextStyle(fontSize: 12, height: 1.35, color: t.hintColor))),
          ])),
        ]),
        const SizedBox(height: 6),
        if (rows.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(s.t('study_rank_empty'), style: TextStyle(fontSize: 12.5, color: t.hintColor, height: 1.5)))
        else ...[
          for (var i = 0; i < top.length; i++) rankRow(context, s, i + 1, top[i]),
          if (rows.length > 3) InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudyRankScreen())),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
              Expanded(child: Text(s.t('study_rank_all'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accentOn(context)))),
              Icon(Icons.chevron_left_rounded, size: 18, color: accentOn(context)),
            ]))),
        ],
      ])));
  }
}

/// سطر واحد في الترتيب: رقم الترتيب، الصورة، الاسم، «أنت»، والوقت، كل واحد في مكانه.
Widget rankRow(BuildContext context, AppState s, int pos, Map r) {
  final t = Theme.of(context);
  final mine = r['mine'] == true;
  final name = '${r['name'] ?? ''}'.trim();
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      SizedBox(
        width: 22,
        child: Text('$pos', textAlign: TextAlign.center, maxLines: 1, softWrap: false,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: pos == 1 ? kPaidGold : t.hintColor)),
      ),
      const SizedBox(width: 10),
      Avatar(photo: r['photo'], name: name, size: 28),
      const SizedBox(width: 10),
      Expanded(
        child: Row(children: [
          Flexible(
            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.start,
              style: TextStyle(fontSize: 13, fontWeight: mine ? FontWeight.w800 : FontWeight.w600)),
          ),
          if (mine) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: accentOn(context).withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
              child: Text(s.t('study_rank_me'), maxLines: 1, softWrap: false,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accentOn(context))),
            ),
          ],
        ]),
      ),
      const SizedBox(width: 10),
      studyTime(r['minutes'] as num?, s,
        style: TextStyle(fontSize: 12, color: t.hintColor, fontWeight: mine ? FontWeight.w700 : FontWeight.w500)),
    ]),
  );
}

/// الوقت في خانات مرتّبة: كل جزء لوحده عشان مفيش حاجة تتلخبط،
/// والترتيب زي ما العربي بيتقري (الساعات الأول من اليمين وبعدها الدقايق).
Widget studyTime(num? minutes, AppState s, {TextStyle? style}) {
  final m = (minutes ?? 0).toInt();
  final h = m ~/ 60, r = m % 60;
  final logical = <String>[];
  if (h > 0) { logical.add('$h'); logical.add(s.t('u_h')); }
  if (r > 0 || h == 0) { logical.add('$r'); logical.add(s.t('u_m')); }
  // العربي بيتقري من اليمين فبنعكس الأجزاء، الإنجليزي بيفضل زي ما هو.
  final rtl = gLang == 'ar';
  final parts = rtl ? logical.reversed.toList() : logical;
  return Row(
    mainAxisSize: MainAxisSize.min,
    textDirection: TextDirection.ltr,
    children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (i > 0) const SizedBox(width: 4),
        Text(parts[i], maxLines: 1, softWrap: false, style: style),
      ],
    ],
  );
}

String fmtStudyMinutes(int m, AppState s) {
  if (m <= 0) return '0 ${s.t('u_m')}';
  final h = m ~/ 60, r = m % 60;
  if (h == 0) return '$r ${s.t('u_m')}';
  return r == 0 ? '$h ${s.t('u_h')}' : '$h ${s.t('u_h')} $r ${s.t('u_m')}';
}

/// الترتيب الكامل: أعلى ١٠ في المنطقة.
class StudyRankScreen extends StatefulWidget {
  const StudyRankScreen({super.key});
  @override
  State<StudyRankScreen> createState() => _StudyRankScreenState();
}

class _StudyRankScreenState extends State<StudyRankScreen> {
  Map<String, dynamic>? rank;
  String scope = 'all';
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    final s = context.read<AppState>();
    try { final r = await s.api.studyLeaderboard(scope); if (mounted) setState(() => rank = r); } catch (_) {}
  }
  void _pick(String v) { if (v == scope) return; setState(() { scope = v; rank = null; }); load(); }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final rows = (rank?['rows'] as List? ?? const []).cast<Map>();
    final myRank = (rank?['my_rank'] as num?)?.toInt();
    final myMin = (rank?['my_minutes'] as num?)?.toInt() ?? 0;
    final inside = myRank != null && myRank <= rows.length;
    return Scaffold(
      appBar: AppBar(title: Text(scope == 'school' ? s.t('lb_school_rank') : scope == 'city' ? s.t('study_rank') : s.t('lb_rank'))),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 4), child: Row(children: [
          for (final v in const ['all', 'school', 'city']) Padding(padding: const EdgeInsetsDirectional.only(end: 6),
            child: FilterChip(label: Text(s.t('lb_$v')), selected: scope == v, onSelected: (_) => _pick(v))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: Align(alignment: AlignmentDirectional.centerStart,
          child: Text(s.t('lb_note'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)))),
        Expanded(child: rank == null ? const Center(child: DairaLoader())
          : ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
              if (rows.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(scope == 'all' ? s.t('study_rank_empty') : s.t('lb_empty_scope'),
                  style: TextStyle(fontSize: 13, height: 1.6, color: Theme.of(context).hintColor)))
              else Card(clipBehavior: Clip.antiAlias, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final r in rows) rankRow(context, s, (r['rank'] as num?)?.toInt() ?? (rows.indexOf(r) + 1), r),
                ]))),
              if (myRank != null && !inside) Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('lb_your_rank'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Card(clipBehavior: Clip.antiAlias, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    rankRow(context, s, myRank, {'name': '${s.me?['name'] ?? ''}', 'photo': s.me?['photo'], 'minutes': myMin, 'mine': true}),
                  ]))),
              ])),
            ])),
      ]),
    );
  }
}
