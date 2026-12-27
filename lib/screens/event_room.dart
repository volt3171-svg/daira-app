import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';
import '../glass_theme.dart';

/// One room per event: the event chat and, for tournaments, the bracket.
class EventRoomScreen extends StatefulWidget {
  const EventRoomScreen({
    super.key,
    required this.id,
    required this.title,
    required this.isTournament,
  });
  final int id;
  final String title;
  final bool isTournament;
  @override
  State<EventRoomScreen> createState() => _EventRoomScreenState();
}

class _EventRoomScreenState extends State<EventRoomScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: widget.isTournament ? 2 : 1,
    vsync: this,
  );
  List<Map<String, dynamic>> msgs = [];
  Map<String, dynamic>? bracket;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _loadChat();
    if (widget.isTournament) _loadBracket();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _loadChat();
      if (widget.isTournament) _loadBracket();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadChat() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.eventChatList(widget.id);
      if (mounted) setState(() => msgs = r);
    } catch (_) {}
  }

  Future<void> _loadBracket() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.eventBracket(widget.id);
      if (mounted) setState(() => bracket = r);
    } catch (_) {}
  }

  Future<void> _send() async {
    final s = context.read<AppState>();
    final text = _input.text.trim();
    if (text.isEmpty || busy) return;
    setState(() => busy = true);
    _input.clear();
    try {
      await s.api.eventChatSend(widget.id, text);
      await _loadChat();
      _scroll.animateTo(
        0,
        duration: Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        bottom: widget.isTournament
            ? TabBar(
                controller: _tabs,
                tabs: [
                  Tab(text: T('conversation')),
                  Tab(text: T('bracket')),
                ],
              )
            : null,
      ),
      body: widget.isTournament
          ? TabBarView(controller: _tabs, children: [_chat(s), _bracketView(s)])
          : _chat(s),
    );
  }

  Widget _chat(AppState s) => Column(
    children: [
      Expanded(
        child: msgs.isEmpty
            ? Center(
                child: Text(
                  T('no_msgs_start'),
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
              )
            : ListView.builder(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                itemCount: msgs.length,
                itemBuilder: (c, i) {
                  final m = msgs[msgs.length - 1 - i];
                  final mine = m['mine'] == true;
                  return Align(
                    alignment: mine
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.78,
                      ),
                      decoration: BoxDecoration(
                        color: mine
                            ? kPrimary
                            : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(15),
                          topRight: const Radius.circular(15),
                          bottomLeft: Radius.circular(mine ? 15 : 4),
                          bottomRight: Radius.circular(mine ? 4 : 15),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!mine)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                '${m['name'] ?? ''}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                            ),
                          Text(
                            '${m['body'] ?? ''}',
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.4,
                              color: mine ? Colors.white : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(hintText: T('write_event_msg')),
                ),
              ),
              const SizedBox(width: 8),
              GlassCircleButton(
                icon: Icons.send_rounded,
                size: 44,
                onTap: busy ? null : _send,
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _bracketView(AppState s) {
    final b = bracket;
    if (b == null) return const Center(child: DairaLoader());
    final rounds = (b['rounds'] as List?)?.cast<Map>() ?? const [];
    if (rounds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.account_tree_outlined, size: 40),
              const SizedBox(height: 10),
              Text(
                T('bracket_not_yet'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                T('bracket_admin_note'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).hintColor,
                ),
              ),
              if (s.isSuperAdmin)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton(
                    onPressed: _generate,
                    child: Text(T('make_bracket')),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadBracket,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final r in rounds) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                TP('round_n', {'n': r['round']}),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final m in (r['matches'] as List).cast<Map>())
              _matchCard(m, s),
          ],
          if (s.isSuperAdmin)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton(
                onPressed: _generate,
                child: Text(T('regen_bracket')),
              ),
            ),
        ],
      ),
    );
  }

  Widget _matchCard(Map m, AppState s) {
    final done = m['status'] == 'done';
    final ready = m['status'] == 'ready';
    String side(String n, int? score, bool win) =>
        '${n.isEmpty ? '—' : n}${score != null ? '  $score' : ''}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    side(
                      '${m['a'] ?? ''}',
                      m['a_score'] as int?,
                      m['winner'] == 'a',
                    ),
                    style: TextStyle(
                      fontWeight: m['winner'] == 'a'
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: m['winner'] == 'a' ? kSlate : null,
                    ),
                  ),
                ),
                const Text('×', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    side(
                      '${m['b'] ?? ''}',
                      m['b_score'] as int?,
                      m['winner'] == 'b',
                    ),
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontWeight: m['winner'] == 'b'
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: m['winner'] == 'b' ? kSlate : null,
                    ),
                  ),
                ),
              ],
            ),
            if (s.isSuperAdmin && ready)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _score(m),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(T('save_score')),
                  ),
                ),
              ),
            if (!done && !ready)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    T('waiting_winner'),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _score(Map m) async {
    final s = context.read<AppState>();
    final a = TextEditingController(), b = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: '${m['a']} × ${m['b']}',
      okLabel: T('save'),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: a,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${m['a']}'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: b,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${m['b']}'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await s.api.adminMatchResult(
        (m['id'] as num).toInt(),
        int.tryParse(a.text.trim()) ?? 0,
        int.tryParse(b.text.trim()) ?? 0,
      );
      await _loadBracket();
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    }
  }

  Future<void> _generate() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      await s.api.adminGenerateBracket(widget.id);
      await _loadBracket();
      if (mounted) toast(context, T('bracket_made'));
    } catch (x) {
      if (mounted) toast(context, s.err(x), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
