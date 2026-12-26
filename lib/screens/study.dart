import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'challenges.dart';
import 'ai.dart';
import '../strings.dart';

String _dur(int m, AppState s) {
  if (m <= 0) return '0 ${s.t('study_min')}';
  if (m < 60) return '$m ${s.t('study_min')}';
  final h = m ~/ 60, r = m % 60;
  return r == 0 ? '$h ${s.t('study_hour')}' : '$h ${s.t('study_hour')} $r ${s.t('study_min')}';
}

String _clock(int secs) {
  final h = secs ~/ 3600, m = (secs % 3600) ~/ 60, s2 = secs % 60;
  final p = (int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '${p(h)}:${p(m)}:${p(s2)}' : '${p(m)}:${p(s2)}';
}

String _when(dynamic iso) {
  final d = DateTime.tryParse((iso ?? '').toString())?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final diff = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  final day = diff == 0 ? T('plus_today') : diff == 1 ? T('tomorrow') : '${d.day}/${d.month}';
  return '$day · ${hm12(d.hour, d.minute)}';
}

/// Study timer: the database keeps the clock, the app only starts and stops it.
class StudyTimerScreen extends StatefulWidget {
  const StudyTimerScreen({super.key});
  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> {
  Map<String, dynamic>? stats;
  Map<String, dynamic>? running;
  bool busy = false;
  int elapsed = 0;
  Timer? tick;
  DateTime lastBeat = DateTime.now();

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { tick?.cancel(); super.dispose(); }

  void _startTick() {
    tick?.cancel();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final r = running;
      if (r == null) return;
      final started = DateTime.tryParse('${r['started_at']}')?.toLocal();
      if (started != null) setState(() => elapsed = DateTime.now().difference(started).inSeconds);
      if (DateTime.now().difference(lastBeat) > const Duration(minutes: 5)) {
        lastBeat = DateTime.now();
        final st = context.read<AppState>();
        st.api.studyHeartbeat().then((r) {
          final got = (r['awarded'] as num?)?.toInt() ?? 0;
          if (got > 0 && mounted) toast(context, T('study_hour_toast').replaceAll('{n}', '$got'), kind: ToastKind.done);
        }).catchError((_) => <String, dynamic>{});
      }
    });
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final st = await s.api.studyStats();
      final r = st['running'] as Map?;
      if (mounted) {
        setState(() {
          stats = st;
          running = r == null ? null : Map<String, dynamic>.from(r);
          elapsed = (r?['seconds'] as num?)?.toInt() ?? 0;
        });
        if (running != null) _startTick(); else tick?.cancel();
      }
    } catch (e) { if (mounted) toast(context, s.err(e), kind: ToastKind.error); }
  }

  Future<void> _start() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try { await s.api.studyStart(); await load(); }
    catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> _stop() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final r = await s.api.studyStop();
      final ok = '${r['status']}' == 'saved';
      if (mounted) toast(context, ok ? '${s.t('study_saved')} · ${_dur((r['minutes'] as num).toInt(), s)}' : s.t('study_discarded'), kind: ToastKind.done);
      final got = (r['awarded'] as num?)?.toInt() ?? 0;
      if (mounted && got > 0) toast(context, s.t('study_hour_toast').replaceAll('{n}', '$got'), kind: ToastKind.done);
      await load();
    } catch (x) { if (mounted) toast(context, s.err(x), kind: ToastKind.error); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = stats;
    final on = running != null;
    final recent = ((st?['recent'] as List?)?.cast<Map>() ?? const []).where((r) => r['minutes'] != null).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('study_timer'))),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.18), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.auto_awesome_rounded, color: accentOn(context), size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('ai_open'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 2),
              Text(s.t('ai_hint'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
            ])),
            const Icon(Icons.chevron_left_rounded, size: 18),
          ])))),
        const SizedBox(height: 10),
        Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChallengesScreen())),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: accentOn(context).withOpacity(0.18), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.emoji_events_rounded, color: accentOn(context), size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(s.t('challenges'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            const Icon(Icons.chevron_left_rounded, size: 18),
          ])))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16), child: Column(children: [
          Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle,
            color: (on ? kSlate : kPrimary).withOpacity(0.14), border: Border.all(color: (on ? kSlate : kPrimary).withOpacity(0.45), width: 2)),
            child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(on ? _clock(elapsed) : _clock(0), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(height: 4),
              Text(on ? s.t('study_running') : s.t('study_stopped'), style: TextStyle(fontSize: 13, color: on ? kSlate : Theme.of(context).hintColor, fontWeight: FontWeight.w700)),
            ]))),
          const SizedBox(height: 20),
          on
            ? FilledButton.tonal(onPressed: busy ? null : _stop, child: Text(s.t('study_stop')))
            : FilledButton(onPressed: busy ? null : _start, child: Text(s.t('study_start'))),
          const SizedBox(height: 10),
          Text(s.t('study_hint'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor, height: 1.4)),
          const SizedBox(height: 6),
          Text(s.t('study_server_hint'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor.withValues(alpha: .8), height: 1.4)),
        ]))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('study_today'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            const SizedBox(height: 6),
            Text(_dur((st?['today_minutes'] as num?)?.toInt() ?? 0, s), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: accentOn(context))),
          ])))),
          const SizedBox(width: 10),
          Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('study_week'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            const SizedBox(height: 6),
            Text(_dur((st?['week_minutes'] as num?)?.toInt() ?? 0, s), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          ])))),
        ]),
        const SizedBox(height: 18),
        Text(s.t('study_recent'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (recent.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(s.t('study_none'), style: TextStyle(color: Theme.of(context).hintColor))),
        for (final r in recent) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
          Icon(r['discarded'] == true ? Icons.timer_off_outlined : Icons.timer_rounded, size: 18, color: r['discarded'] == true ? kPink : kSlate),
          const SizedBox(width: 10),
          Expanded(child: Text(_when(r['started_at']), style: const TextStyle(fontSize: 13.5))),
          Text(r['discarded'] == true ? s.t('study_discarded') : _dur((r['minutes'] as num?)?.toInt() ?? 0, s),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r['discarded'] == true ? kPink : null),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
      ])),
    );
  }
}
