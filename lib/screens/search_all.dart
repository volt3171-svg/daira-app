import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../strings.dart';
import '../widgets.dart';
import 'chat.dart';
import 'events.dart';
import 'groups.dart';
import 'spots.dart';

/// بحث واحد في كل حاجة التطبيق بيدوّر عليها فعلاً:
/// المحادثات (عندنا محليًا)، الناس، المجموعات، الفعاليات، وأماكن المذاكرة.
/// أي نوع مفيش له استعلام في السيرفر مش بيظهر هنا خالص، مش بنعرض قسم فاضي.
class SearchAllScreen extends StatefulWidget {
  const SearchAllScreen({super.key});

  @override
  State<SearchAllScreen> createState() => _SearchAllScreenState();
}

class _SearchAllScreenState extends State<SearchAllScreen> {
  final _q = TextEditingController();
  final _focus = FocusNode();
  Timer? _t;

  String _term = '';
  bool _busy = false;

  List<Map<String, dynamic>> people = [];
  List<Map<String, dynamic>> groups = [];
  List<Map<String, dynamic>> events = [];
  List<Map<String, dynamic>> spots = [];
  List<dynamic> chats = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _t?.cancel();
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onType(String v) {
    _t?.cancel();
    setState(() => _term = v.trim());
    if (v.trim().isEmpty) {
      setState(() { people = []; groups = []; events = []; spots = []; chats = []; _busy = false; });
      return;
    }
    _t = Timer(const Duration(milliseconds: 320), () => _run(v.trim()));
  }

  Future<void> _run(String q) async {
    final s = context.read<AppState>();
    setState(() => _busy = true);
    final lower = q.toLowerCase();
    final localChats = s.convs.where((c) {
      final name = '${c['name'] ?? ''}'.toLowerCase();
      final last = '${(c['last'] as Map?)?['text'] ?? ''}'.toLowerCase();
      return name.contains(lower) || last.contains(lower);
    }).toList();

    List<Map<String, dynamic>> p = [];
    List<Map<String, dynamic>> g = [];
    List<Map<String, dynamic>> e = [];
    List<Map<String, dynamic>> sp = [];
    await Future.wait([
      s.api.searchPeople(q).then((r) => p = r).catchError((_) => p = []),
      s.api.listGroups(q: q).then((r) => g = r).catchError((_) => g = []),
      s.api.events(q: q).then((r) => e = r).catchError((_) => e = []),
      s.api.spots(q: q).then((r) => sp = r).catchError((_) => sp = []),
    ]);
    if (!mounted || _term != q) return;
    setState(() {
      chats = localChats;
      people = p;
      groups = g;
      events = e;
      spots = sp;
      _busy = false;
    });
  }

  Future<void> _openChat(Map c) async {
    final s = context.read<AppState>();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(c))));
    s.refreshConvs();
  }

  Future<void> _openPerson(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    try {
      final id = await s.api.startDm('${u['id']}');
      final c = await s.api.conv(id);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: c ?? {'id': id, 'type': 'dm', 'name': u['name'], 'other_id': u['id']})));
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _openGroup(Map g) async {
    final s = context.read<AppState>();
    try {
      final c = g['joined'] == true ? null : await s.api.joinGroup((g['id'] as num).toInt());
      await s.refreshConvs();
      final conv = c ?? s.convs.firstWhere((x) => x['id'] == g['id']);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(conv))));
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Widget _head(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
        child: Text(label,
            style: TextStyle(fontFamily: kHeadFont, fontSize: 12.5, fontWeight: FontWeight.w700, color: Theme.of(context).hintColor)),
      );

  Widget _tile({required Widget leading, required String title, String? sub, String kind = '', required VoidCallback onTap}) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(children: [
            leading,
            const SizedBox(width: 11),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                nameWithBadge(title, kind: kind, badge: 14, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                if (sub != null && sub.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
                ],
              ]),
            ),
            Icon(Icons.chevron_left_rounded, size: 18, color: Theme.of(context).hintColor),
          ]),
        ),
      );

  Widget _bubbleIcon(IconData i) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
        child: Icon(i, size: 19, color: accentOn(context)),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = context.watch<AppState>();
    final none = !_busy && _term.isNotEmpty && chats.isEmpty && people.isEmpty && groups.isEmpty && events.isEmpty && spots.isEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(children: [
                InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => Navigator.pop(context),
                  child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.arrow_forward_rounded, size: 22, color: t.hintColor)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accentOn(context), width: 1.4),
                    ),
                    child: Row(children: [
                      Icon(Icons.search_rounded, color: accentOn(context), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _q,
                          focusNode: _focus,
                          onChanged: _onType,
                          style: const TextStyle(fontSize: 14),
                          cursorColor: accentOn(context),
                          cursorWidth: 2,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: T('search_all_hint'),
                            hintStyle: TextStyle(color: t.hintColor, fontSize: 14),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_q.text.isNotEmpty)
                        GestureDetector(
                          onTap: () { _q.clear(); _onType(''); },
                          child: Icon(Icons.close_rounded, size: 18, color: t.hintColor),
                        ),
                    ]),
                  ),
                ),
              ]),
            ),
            if (_busy) LinearProgressIndicator(minHeight: 2, color: accentOn(context), backgroundColor: Colors.transparent),
            Expanded(
              child: none
                  ? EmptyState(Icons.search_off_rounded, s.t('no_results'))
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                      if (chats.isNotEmpty) _head(s.t('chats_word')),
                      for (final c in chats)
                        _tile(
                          leading: c['type'] == 'group'
                              ? GroupAvatar(photo: c['photo'], kind: c['kind'], name: '${c['name'] ?? ''}', size: 40)
                              : Avatar(photo: c['photo'], name: '${c['name'] ?? ''}', size: 40),
                          title: '${c['name'] ?? ''}',
                          sub: '${(c['last'] as Map?)?['text'] ?? ''}',
                          onTap: () => _openChat(c),
                        ),
                      if (people.isNotEmpty) _head(s.t('people')),
                      for (final u in people)
                        _tile(
                          leading: Avatar(photo: u['photo'], name: '${u['name'] ?? ''}', size: 40),
                          title: '${u['name'] ?? ''}',
                          kind: '${u['verified_kind'] ?? ''}',
                          sub: '${u['username'] == null ? '' : '@${u['username']}'}',
                          onTap: () => _openPerson(u),
                        ),
                      if (groups.isNotEmpty) _head(s.t('group_plural')),
                      for (final g in groups)
                        _tile(
                          leading: GroupAvatar(photo: g['photo'], kind: g['kind'], name: '${g['name'] ?? ''}', size: 40),
                          title: '${g['name'] ?? ''}',
                          sub: '${g['description'] ?? ''}',
                          onTap: () => _openGroup(g),
                        ),
                      if (events.isNotEmpty) _head(s.t('events_word')),
                      for (final e in events)
                        _tile(
                          leading: _bubbleIcon(Icons.event_rounded),
                          title: '${e['title'] ?? ''}',
                          sub: '${e['area'] ?? ''} ${e['starts_at'] == null ? '' : '· ${_date('${e['starts_at']}')}'}',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventScreen(id: (e['id'] as num).toInt()))),
                        ),
                      if (spots.isNotEmpty) _head(s.t('study_spots')),
                      for (final p in spots)
                        _tile(
                          leading: _bubbleIcon(Icons.menu_book_rounded),
                          title: LField(p, 'name'),
                          sub: '${p['area'] ?? ''}',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SpotScreen(id: (p['id'] as num).toInt()))),
                        ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }

  String _date(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return '${d.day}/${d.month}';
  }
}
