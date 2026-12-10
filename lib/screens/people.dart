import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';

/// People: find someone by @username, add as friend, accept requests, start a 1-1 chat.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});
  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 2, vsync: this);
  final _q = TextEditingController();
  Timer? _t;
  List<Map<String, dynamic>> results = [];
  List<Map<String, dynamic>> friends = [];
  List<Map<String, dynamic>> requests = [];
  bool loading = true;
  bool searching = false;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _t?.cancel(); _q.dispose(); tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final f = await s.api.myFriends();
      final r = await s.api.friendRequests();
      if (!mounted) return;
      setState(() { friends = f; requests = r; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  Future<void> _search(String q) async {
    final s = context.read<AppState>();
    if (q.trim().isEmpty) { setState(() => results = []); return; }
    setState(() => searching = true);
    try {
      final r = await s.api.searchPeople(q.trim());
      if (mounted) setState(() { results = r; searching = false; });
    } catch (_) { if (mounted) setState(() => searching = false); }
  }

  Future<void> _add(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.friendRequest('${u['id']}');
      if (!mounted) return;
      _toast(r == 'sent' ? s.t('request_sent_ok') : r == 'accepted' ? s.t('accept') : s.t('requested'));
      await _load();
      await _search(_q.text);
    } catch (e) { if (mounted) _toast(s.err(e)); }
  }

  Future<void> _respond(int id, bool accept) async {
    final s = context.read<AppState>();
    try {
      await s.api.friendRespond(id, accept);
      await _load();
      await _search(_q.text);
    } catch (e) { if (mounted) _toast(s.err(e)); }
  }

  Future<void> _remove(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    try {
      await s.api.friendRemove('${u['id']}');
      if (!mounted) return;
      _toast(s.t('friend_removed'));
      await _load();
      await _search(_q.text);
    } catch (e) { if (mounted) _toast(s.err(e)); }
  }

  Future<void> _chat(Map<String, dynamic> u) async {
    final s = context.read<AppState>();
    try {
      final id = await s.api.startDm('${u['id']}');
      final c = await s.api.conv(id);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: c ?? {'id': id, 'type': 'dm', 'name': u['name'], 'other_id': u['id']})));
    } catch (e) { if (mounted) _toast(s.err(e)); }
  }

  void _toast(String m, {ToastKind kind = ToastKind.error}) => showToast(context, m, kind: kind);

  Widget _avatar(Map<String, dynamic> u) => Avatar(photo: u['photo'], name: '${u['name'] ?? ''}', size: 46);

  Widget _friendButton(AppState s, Map<String, dynamic> u) {
    final st = '${u['friend_state'] ?? 'none'}';
    if (st == 'friends') {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: s.t('chat_with'), icon: const Icon(Icons.chat_bubble_outline_rounded, color: kPrimary), onPressed: () => _chat(u)),
        IconButton(tooltip: s.t('remove_friend'), icon: const Icon(Icons.person_remove_outlined, color: kPink), onPressed: () => _remove(u)),
      ]);
    }
    if (st == 'pending_out') {
      return Text(s.t('requested'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor));
    }
    if (st == 'pending_in') {
      return FilledButton.tonal(onPressed: () => _add(u), child: Text(s.t('accept')));
    }
    return FilledButton.tonal(onPressed: () => _add(u), child: Text(s.t('add_friend')));
  }

  Widget _row(AppState s, Map<String, dynamic> u) => Card(child: ListTile(
    leading: _avatar(u),
    title: Text('${u['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
    subtitle: Text([
      if ((u['username'] ?? '') != '') '@${u['username']}',
      if ((u['city'] ?? '') != '') '${u['city']}',
    ].join(' · '), style: const TextStyle(fontSize: 12.5)),
    trailing: _friendButton(s, u),
  ));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: Text(s.t('people')),
        bottom: TabBar(controller: tabs, tabs: [
          Tab(text: '${s.t('friends')} (${friends.length})'),
          Tab(text: s.t('search_people')),
        ]),
      ),
      body: TabBarView(controller: tabs, children: [
        RefreshIndicator(onRefresh: _load, child: loading
          ? const Center(child: DairaLoader())
          : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad), children: [
              if (requests.isNotEmpty) ...[
                Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4), child: Text(s.t('requests'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                for (final r in requests) Card(child: ListTile(
                  leading: _avatar(r),
                  title: Text('${r['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  subtitle: Text('@${r['username'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    FilledButton.tonal(onPressed: () => _respond((r['request_id'] as num).toInt(), true), child: Text(s.t('accept'))),
                    const SizedBox(width: 6),
                    TextButton(onPressed: () => _respond((r['request_id'] as num).toInt(), false), child: Text(s.t('decline'))),
                  ]),
                )),
                const SizedBox(height: 10),
              ],
              if (friends.isEmpty && requests.isEmpty) Padding(padding: const EdgeInsets.only(top: 60), child: EmptyState(Icons.people_outline_rounded, s.t('no_friends'))),
              for (final f in friends) _row(s, {...f, 'friend_state': 'friends'}),
            ])),
        ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad), children: [
          TextField(controller: _q, decoration: InputDecoration(hintText: s.t('people_hint'), prefixIcon: const Icon(Icons.search)),
            onChanged: (v) { _t?.cancel(); _t = Timer(const Duration(milliseconds: 350), () => _search(v)); }),
          const SizedBox(height: 10),
          if (searching) const Padding(padding: EdgeInsets.all(20), child: Center(child: DairaLoader(size: 44))),
          if (!searching && results.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Text(s.t('search_people'), textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor))),
          for (final u in results) _row(s, u),
        ]),
      ]),
    );
  }
}

/// Set or change @username from the profile screen.
Future<bool> showUsernameDialog(BuildContext context) async {
  final s = context.read<AppState>();
  final ctl = TextEditingController(text: await s.api.myUsername());
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
    title: Text(s.t('set_username')),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: ctl, decoration: InputDecoration(prefixText: '@', hintText: 'salma_22')),
      const SizedBox(height: 8),
      Text(s.t('username_hint'), style: const TextStyle(fontSize: 11.5, height: 1.4)),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
      FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(s.t('save'))),
    ],
  ));
  if (ok != true) return false;
  try {
    final want = ctl.text.trim().replaceAll('@', '');
    final av = await s.api.usernameAvailable(want);
    if (av['ok'] != true) {
      if (context.mounted) showToast(context, s.t('${av['reason']}'), kind: ToastKind.error);
      return false;
    }
    await s.api.setUsername(want);
    final me = await s.api.me();
    s.setMe(me);
    if (context.mounted) showToast(context, s.t('username_saved'), kind: ToastKind.done);
    return true;
  } catch (e) {
    if (context.mounted) showToast(context, s.err(e), kind: ToastKind.error);
    return false;
  }
}
