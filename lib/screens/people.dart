import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';

/// زرار صغير جوه صف نتيجة البحث. الثيم بيدي كل الأزرار عرض الشاشة، فبنجبره هنا على حجمه الطبيعي.
ButtonStyle friendBtnStyle() => FilledButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );

/// صف شخص واحد في نتايج البحث: صورة، الاسم، @اليوزرنيم، والإجراء على الشمال.
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.user, required this.action});
  final Map<String, dynamic> user;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final uname = '${user['username'] ?? ''}';
    final line = [
      if (uname.isNotEmpty) '@$uname',
      if ('${user['city'] ?? ''}'.isNotEmpty) '${user['city']}',
      if ('${user['school'] ?? ''}'.isNotEmpty) '${user['school']}',
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Avatar(photo: user['photo'], name: '${user['name'] ?? ''}', size: 44),
        title: Text('${user['name'] ?? ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        subtitle: line.isEmpty
            ? null
            : Text(line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5)),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: action,
        ),
      ),
    );
  }
}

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
  bool searchOpen = false;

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
      return FilledButton.tonal(style: friendBtnStyle(), onPressed: () => _add(u), child: Text(s.t('accept')));
    }
    return FilledButton.tonal(style: friendBtnStyle(), onPressed: () => _add(u), child: Text(s.t('add_friend')));
  }

  Widget _row(AppState s, Map<String, dynamic> u) =>
      PersonRow(user: u, action: _friendButton(s, u));

  /// البحث بيفتح من الهيدر نفسه، مش خانه فوق المحتوى، عشان ميزحمش الشاشة.
  void _toggleSearch() {
    setState(() {
      searchOpen = !searchOpen;
      if (searchOpen) {
        tabs.animateTo(1);
      } else {
        _q.clear();
        results = [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: searchOpen
            ? TextField(
                controller: _q,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.t('people_hint'),
                  border: InputBorder.none,
                  isDense: true,
                ),
                onChanged: (v) {
                  _t?.cancel();
                  _t = Timer(const Duration(milliseconds: 350), () => _search(v));
                },
              )
            : Text(s.t('people')),
        actions: [
          IconButton(
            tooltip: searchOpen ? s.t('cancel') : s.t('search'),
            icon: Icon(searchOpen ? Icons.close_rounded : Icons.search_rounded),
            onPressed: _toggleSearch,
          ),
          const SizedBox(width: 4),
        ],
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
                    FilledButton.tonal(style: friendBtnStyle(), onPressed: () => _respond((r['request_id'] as num).toInt(), true), child: Text(s.t('accept'))),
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
          if (searching) const Padding(padding: EdgeInsets.all(20), child: Center(child: DairaLoader(size: 44))),
          if (!searching && results.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Text(_q.text.trim().isEmpty ? s.t('search_people') : s.t('no_results'), textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor))),
          for (final u in results) _row(s, u),
        ]),
      ]),
    );
  }
}

/// شاشة كاملة لتحديد أو تغيير @اليوزرنيم. بترجّع true لو اتغيّر فعلاً.
Future<bool> showUsernameDialog(BuildContext context) async {
  final r = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const UsernameScreen()));
  return r == true;
}

/// شاشة اليوزرنيم: هيدر التطبيق العادي بالرجوع، الخانة، سطر التوضيح، وزرار الحفظ.
class UsernameScreen extends StatefulWidget {
  const UsernameScreen({super.key});
  @override
  State<UsernameScreen> createState() => _UsernameScreenState();
}

class _UsernameScreenState extends State<UsernameScreen> {
  final ctl = TextEditingController();
  bool loading = true, saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final u = await s.api.myUsername();
      if (mounted) setState(() { ctl.text = u; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    final s = context.read<AppState>();
    final want = ctl.text.trim().replaceAll('@', '');
    setState(() => saving = true);
    try {
      final av = await s.api.usernameAvailable(want);
      if (av['ok'] != true) {
        if (mounted) {
          setState(() => saving = false);
          toast(context, s.t('${av['reason']}'), kind: ToastKind.error);
        }
        return;
      }
      await s.api.setUsername(want);
      final me = await s.api.me();
      s.setMe(me);
      if (!mounted) return;
      toast(context, s.t('username_saved'), kind: ToastKind.done);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('set_username'))),
      body: loading
          ? const Center(child: DairaLoader())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              children: [
                TextField(
                  controller: ctl,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  decoration: const InputDecoration(prefixText: '@'),
                ),
                const SizedBox(height: 10),
                Text(s.t('username_hint'), style: TextStyle(fontSize: 11.5, height: 1.5, color: t.hintColor)),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: saving ? null : _save,
                    child: saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(s.t('save'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ),
              ],
            ),
    );
  }
}
