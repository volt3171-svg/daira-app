import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'join_group.dart';
import 'create_group.dart';
import 'chat.dart';
import 'profile.dart';
import '../strings.dart';

IconData kindIcon(String? k) => switch (k) {
  'area' => Icons.location_on_rounded,
  'university' => Icons.school_rounded,
  _ => Icons.interests_rounded,
};
Color kindColor(String? k) => switch (k) {
  'area' => kSlate,
  'university' => kPrimary,
  _ => kPink,
};

class GroupIcon extends StatelessWidget {
  final String? kind;
  final double size;
  const GroupIcon({super.key, this.kind, this.size = 48});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: kindColor(kind).withOpacity(0.2),
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(kindIcon(kind), color: kindColor(kind), size: size * 0.5),
  );
}

/// صورة الجروب: الصورة الحقيقية لو موجودة، وأيقونة النوع بس لو مفيش صورة.
class GroupAvatar extends StatelessWidget {
  final String? photo;
  final String? kind;
  final String name;
  final double size;
  const GroupAvatar({
    super.key,
    this.photo,
    this.kind,
    this.name = '',
    this.size = 48,
  });
  @override
  Widget build(BuildContext context) {
    if (photo == null || photo!.isEmpty)
      return GroupIcon(kind: kind, size: size);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.32),
      child: SignedImage(
        bucket: 'avatars',
        path: photo!,
        width: size,
        height: size,
        cacheWidth: (size * 3).toInt(),
        fallback: GroupIcon(kind: kind, size: size),
      ),
    );
  }
}

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});
  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  List<dynamic> groups = [];
  String? kind;
  String q = '';
  Timer? _t;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await context.read<AppState>().api.listGroups(q: q, kind: kind);
      if (mounted) setState(() => groups = r);
    } catch (_) {}
  }

  Future<void> open(Map g) async {
    final s = context.read<AppState>();
    try {
      final c = g['joined'] == true
          ? null
          : await s.api.joinGroup((g['id'] as num).toInt());
      await s.refreshConvs();
      final conv = c ?? s.convs.firstWhere((x) => x['id'] == g['id']);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(conv)),
        ),
      );
      load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  void create() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
    );
  }

  void joinByCode() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const JoinGroupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(
        title: Text(s.t('groups')),
        actions: [
          IconButton(
            tooltip: s.t('join_by_code'),
            icon: const Icon(Icons.key_rounded),
            onPressed: joinByCode,
          ),
        ],
      ),
      floatingActionButton: GlassPillButton(
        onTap: create,
        icon: Icons.add_rounded,
        label: s.t('create_group'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: s.t('search'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) {
                q = v;
                _t?.cancel();
                _t = Timer(const Duration(milliseconds: 300), load);
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final x in [null, 'area', 'university', 'interest'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s.t(x ?? 'all')),
                      selected: kind == x,
                      onSelected: (_) {
                        setState(() => kind = x);
                        load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: groups.isEmpty
                ? EmptyState(Icons.groups_rounded, s.t('discover'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      12,
                      8,
                      12,
                      kTabBarListPad,
                    ),
                    itemCount: groups.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final g = groups[i];
                      return Card(
                        child: ListTile(
                          leading: Hero(
                            tag: 'g-${g['id']}',
                            child: GroupAvatar(
                              photo: g['photo'],
                              kind: g['kind'],
                              name: '${g['name'] ?? ''}',
                              size: 50,
                            ),
                          ),
                          title: Text(
                            g['name'],
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${s.t(g['kind'])} · ${g['members']} ${s.t('members')}${(g['description'] ?? '').isNotEmpty ? '\n${g['description']}' : ''}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: (g['description'] ?? '').isNotEmpty,
                          trailing: g['joined'] == true
                              ? Chip(
                                  label: Text(
                                    s.t('joined'),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                )
                              : FilledButton(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(70, 38),
                                  ),
                                  onPressed: () => open(g),
                                  child: Text(s.t('join')),
                                ),
                          onTap: () => open(g),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class GroupInfoScreen extends StatefulWidget {
  final int convId;
  const GroupInfoScreen({super.key, required this.convId});
  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  Map<String, dynamic>? g;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await context.read<AppState>().api.groupInfo(widget.convId);
      if (mounted) setState(() => g = Map<String, dynamic>.from(r));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (g == null)
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: DairaLoader()),
      );
    final admin = g!['my_role'] == 'admin';
    final members = g!['member_list'] as List;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('group_info'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Hero(
              tag: 'g-${g!['id']}',
              child: GroupAvatar(
                photo: g!['photo'],
                kind: g!['kind'],
                name: '${g!['name'] ?? ''}',
                size: 84,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            g!['name'],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            '${s.t(g!['kind'])} · ${members.length} ${s.t('members')}',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
          if ((g!['description'] ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(g!['description'], textAlign: TextAlign.center),
            ),
          const SizedBox(height: 16),
          ...members.map(
            (u) => ListTile(
              leading: Avatar(photo: u['photo'], name: u['name'], size: 44),
              title: Text(
                u['id'] == s.me!['id']
                    ? '${u['name']} (${s.t('you')})'
                    : u['name'],
              ),
              subtitle: u['role'] == 'admin'
                  ? Text(
                      s.t('admin'),
                      style: TextStyle(color: accentOn(context)),
                    )
                  : null,
              onTap: u['id'] == s.me!['id']
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(userId: u['id']),
                      ),
                    ),
              trailing: admin && u['id'] != s.me!['id']
                  ? IconButton(
                      icon: const Icon(
                        Icons.person_remove_rounded,
                        color: kPink,
                      ),
                      tooltip: s.t('remove_member'),
                      onPressed: () async {
                        if (!await confirmDialog(
                          context,
                          s,
                          okLabel: s.t('remove_member'),
                          danger: true,
                          TP('colon_q', {
                            'a': s.t('remove_member'),
                            'b': u['name'],
                          }),
                        ))
                          return;
                        try {
                          await s.api.removeMember(widget.convId, '${u['id']}');
                          load();
                        } catch (e) {
                          if (mounted)
                            toast(context, s.err(e), kind: ToastKind.error);
                        }
                      },
                    )
                  : null,
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.flag_rounded, color: kPink),
            title: Text(s.t('report_group')),
            onTap: () => reportDialog(context, s, 'group', widget.convId),
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: kPink),
            title: Text(s.t('leave'), style: const TextStyle(color: kPink)),
            onTap: () async {
              if (!await confirmDialog(context, s, s.t('confirm'))) return;
              try {
                await s.api.leaveGroup(widget.convId);
                await s.refreshConvs();
                if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
              } catch (e) {
                if (mounted) toast(context, s.err(e), kind: ToastKind.error);
              }
            },
          ),
        ],
      ),
    );
  }
}
