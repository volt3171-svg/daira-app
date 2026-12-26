import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../share_sheet.dart';
import '../glass_theme.dart';
import '../ink_switch.dart';
import 'chat.dart';
import 'people.dart';
import 'profile.dart';
import '../strings.dart';

/// معلومات الجروب: صورة وبايو، الأعضاء، رابط دعوة حقيقي، والوسائط.
class GroupInfoV2 extends StatefulWidget {
  final int convId;
  const GroupInfoV2({super.key, required this.convId});
  @override
  State<GroupInfoV2> createState() => _GroupInfoV2State();
}

class _GroupInfoV2State extends State<GroupInfoV2> {
  Map<String, dynamic>? g;
  Map<String, dynamic> permissions = {};
  bool changing = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final api = context.read<AppState>().api;
      final result = await Future.wait([
        api.groupInfo(widget.convId),
        api.groupPermissions(widget.convId),
      ]);
      if (mounted)
        setState(() {
          g = result[0];
          permissions = result[1];
        });
    } catch (_) {}
  }

  String get link =>
      'https://dayra-admin.surge.sh/join.html?c=${g?['invite_code'] ?? ''}';

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) toast(context, T('link_copied'), kind: ToastKind.done);
  }

  Future<void> _addMembers(BuildContext c) async {
    final n = await showGlassSheet<int>(
      context: c,
      isScrollControlled: true,
      opaque: true,
      builder: (_) => _AddMembersSheet(convId: widget.convId),
    );
    if (n != null && n > 0) {
      await load();
    }
  }

  Future<void> _share() async {
    final s = context.read<AppState>();
    final name = g?['name'] ?? '';
    try {
      await SharePlus.instance.share(
        ShareParams(text: TP('share_group_msg', {'name': name, 'link': link})),
      );
    } catch (_) {
      await _copy();
    }
  }

  Future<void> _pickPhoto() async {
    final s = context.read<AppState>();
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 82,
    );
    if (x == null) return;
    try {
      await s.api.setGroupPhoto(widget.convId, x);
      await load();
      if (mounted)
        toast(context, T('group_photo_changed'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _editBio() async {
    final s = context.read<AppState>();
    final c = TextEditingController(text: '${g?['description'] ?? ''}');
    final v = await showGlassDialog<String>(
      context: context,
      builder: (ctx) => DairaDialog(
        title: T('group_desc'),
        child: TextField(
          controller: c,
          maxLines: 4,
          maxLength: 300,
          decoration: InputDecoration(hintText: T('write_group_desc')),
        ),
        cancelLabel: T('cancel'),
        confirmLabel: T('save'),
        onCancel: () => Navigator.pop(ctx),
        onConfirm: () => Navigator.pop(ctx, c.text),
      ),
    );
    if (v == null) return;
    try {
      await s.api.updateGroup(widget.convId, description: v);
      await load();
      if (mounted) toast(context, T('desc_updated'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _reset() async {
    final s = context.read<AppState>();
    if (!await confirmDialog(context, s, T('new_link_q'))) return;
    try {
      await s.api.resetGroupInvite(widget.convId);
      await load();
      if (mounted) toast(context, T('new_link_old_closed'));
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _setPermissions(Future<void> Function(Api api) change) async {
    if (changing) return;
    final s = context.read<AppState>();
    setState(() => changing = true);
    try {
      await change(s.api);
      await load();
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  Future<void> _openMemberActions(
    BuildContext anchor,
    AppState s,
    Map member,
  ) async {
    final nav = Navigator.of(anchor, rootNavigator: true);
    final overlay = nav.overlay?.context.findRenderObject();
    final box = anchor.findRenderObject();
    if (overlay is! RenderBox || box is! RenderBox) return;
    final point = box.localToGlobal(Offset.zero, ancestor: overlay);
    final anchorSize = box.size;
    final isAdmin = member['role'] == 'admin';
    final action = await showGeneralDialog<String>(
      context: anchor,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(anchor).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 140),
      transitionBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, __) => LayoutBuilder(
        builder: (context, bounds) {
          final safe = MediaQuery.paddingOf(context);
          final width = (bounds.maxWidth - 24).clamp(0.0, 144.0).toDouble();
          final left = (point.dx + anchorSize.width / 2 - width / 2)
              .clamp(12.0, bounds.maxWidth - width - 12)
              .toDouble();
          final maxTop = (bounds.maxHeight - safe.bottom - 112)
              .clamp(safe.top + 8, double.infinity)
              .toDouble();
          final top = (point.dy + anchorSize.height - 4)
              .clamp(safe.top + 8, maxTop)
              .toDouble();
          final isDark = Theme.of(context).brightness == Brightness.dark;
          Widget item(String action, String label, {bool danger = false}) =>
              InkWell(
                onTap: () => Navigator.of(context).pop(action),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 42),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: danger ? kPink : null,
                        ),
                      ),
                    ),
                  ),
                ),
              );
          return Stack(
            children: [
              Positioned(
                left: left,
                top: top,
                width: width,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Material(
                      color: (isDark ? const Color(0xFF202733) : Colors.white)
                          .withValues(alpha: .72),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            item(
                              isAdmin ? 'demote' : 'promote',
                              s.t(
                                isAdmin
                                    ? 'group_demote_admin'
                                    : 'group_promote_admin',
                              ),
                            ),
                            item('remove', s.t('remove_member'), danger: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'remove' &&
        !await confirmDialog(
          context,
          s,
          TP('remove_user_q', {'name': member['name']}),
          okLabel: T('remove_member'),
          danger: true,
        ))
      return;
    if (!mounted) return;
    final id = '${member['id']}';
    await _setPermissions(
      (api) => action == 'remove'
          ? api.removeMember(widget.convId, id)
          : api.setGroupMemberAdmin(widget.convId, id, action == 'promote'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    if (g == null)
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: DairaLoader()),
      );
    final admin = permissions['my_role'] == 'admin';
    final ownerId = permissions['owner_id'];
    final isOwner = ownerId == s.me?['id'] && ownerId != null;
    final members = (g!['member_list'] as List?) ?? const [];
    final media = ((g!['media'] as List?) ?? const []);
    final count = (g!['member_count'] as num?)?.toInt() ?? members.length;
    final mediaCount = (g!['media_count'] as num?)?.toInt() ?? media.length;
    final desc = '${g!['description'] ?? ''}';

    return Scaffold(
      appBar: AppBar(
        title: Text(T('group_details')),
        actions: [
          IconButton(
            tooltip: T('share'),
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showShareSheet(
              context,
              kind: 'group',
              id: widget.convId,
              name: '${g!['name'] ?? ''}',
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          Center(
            child: Hero(
              tag: 'g-${widget.convId}',
              child: SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: g!['photo'] != null
                        ? Avatar(
                            photo: g!['photo'],
                            name: '${g!['name']}',
                            size: 116,
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1E3B32),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${g!['name']}'.characters.take(2).toString(),
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: accentOn(context),
                              ),
                            ),
                          ),
                  ),
                  if (admin)
                    Positioned(
                      left: 1,
                      bottom: 1,
                      child: InkWell(
                        onTap: _pickPhoto,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.photo_camera_rounded,
                            size: 14,
                            color: kPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${g!['name']}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${TP('n_members', {'n': arNum(count)})} · ${g!['is_public'] == false ? T('group_closed') : T('group_public')}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: t.hintColor),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: glassCardDecoration(context, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      T('description_word'),
                      style: TextStyle(fontSize: 12, color: t.hintColor),
                    ),
                    const Spacer(),
                    if (admin)
                      InkWell(
                        onTap: _editBio,
                        child: Icon(
                          Icons.edit_rounded,
                          size: 15,
                          color: accentOn(context),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  desc.isEmpty
                      ? (admin ? T('tap_pen_for_desc') : T('no_desc'))
                      : desc,
                  style: const TextStyle(fontSize: 14.5, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _tile(
                  context,
                  Icons.search_rounded,
                  T('search'),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _SearchScreen(convId: widget.convId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  context,
                  Icons.photo_library_outlined,
                  T('media'),
                  () => _mediaSheet(context, media),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  context,
                  Icons.person_add_alt_1_rounded,
                  T('add_word'),
                  () => _addMembers(context),
                ),
              ),
            ],
          ),
          if (admin)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                decoration: glassCardDecoration(context, 20),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('group_admins_only_title'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            s.t('group_admins_only_help'),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Semantics(
                      label: s.t('group_admins_only_title'),
                      child: InkSwitch(
                        scale: kInkSwitchRowScale,
                        value: permissions['admins_only'] == true,
                        onChanged: changing
                            ? null
                            : (v) => _setPermissions(
                                (api) =>
                                    api.setGroupAdminsOnly(widget.convId, v),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                TP('media_n', {'n': arNum(mediaCount)}),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (media.isNotEmpty)
                TextButton(
                  onPressed: () => _mediaSheet(context, media),
                  child: Text(
                    T('see_all'),
                    style: TextStyle(color: accentOn(context), fontSize: 13),
                  ),
                ),
            ],
          ),
          if (media.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                T('no_photos_in_group'),
                style: TextStyle(fontSize: 13, color: t.hintColor),
              ),
            )
          else
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: media.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SignedImage(
                    bucket: 'chat',
                    path: '${media[i]}',
                    width: 92,
                    height: 92,
                    cacheWidth: 280,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          Text(
            TP('members_n', {'n': arNum(count)}),
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ...members.map(
            (u) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(
                photo: u['photo'],
                name: '${u['name']}',
                size: 42,
              ),
              title: nameWithBadge(
                '${u['name']}${u['id'] == s.me?['id'] ? T('you_suffix') : ''}',
                kind: '${u['verified_kind'] ?? ''}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: u['id'] == ownerId || u['role'] == 'admin'
                  ? Text(
                      s.t(u['id'] == ownerId ? 'group_owner_label' : 'admin'),
                      style: TextStyle(color: accentOn(context), fontSize: 12),
                    )
                  : null,
              trailing:
                  admin &&
                      !changing &&
                      u['id'] != s.me?['id'] &&
                      u['id'] != ownerId &&
                      (u['role'] != 'admin' || isOwner)
                  ? Builder(
                      builder: (anchor) => IconButton(
                        tooltip: s.t('group_member_actions'),
                        icon: const Icon(Icons.more_vert_rounded),
                        onPressed: () =>
                            _openMemberActions(anchor, s, u as Map),
                      ),
                    )
                  : null,
              onTap: u['id'] == s.me?['id']
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(userId: '${u['id']}'),
                      ),
                    ),
            ),
          ),
          const Divider(height: 26),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.flag_rounded, color: kPink),
            title: Text(s.t('report_group')),
            onTap: () => reportDialog(context, s, 'group', widget.convId),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.logout_rounded, color: kPink),
            title: Text(T('leave_group'), style: TextStyle(color: kPink)),
            onTap: () async {
              if (!await confirmDialog(
                context,
                s,
                T('leave_group_q'),
                okLabel: T('leave'),
                danger: true,
              ))
                return;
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

  Widget _tile(BuildContext c, IconData icon, String label, VoidCallback tap) =>
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: cardColorOf(c),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(icon, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );

  void _mediaSheet(BuildContext context, List media) {
    showGlassSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => media.isEmpty
          ? Padding(
              padding: EdgeInsets.all(30),
              child: Text(T('no_photos_yet')),
            )
          : GridView.count(
              crossAxisCount: 3,
              padding: const EdgeInsets.all(12),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: media
                  .map<Widget>(
                    (p) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SignedImage(
                        bucket: 'chat',
                        path: '$p',
                        width: 120,
                        height: 120,
                        cacheWidth: 320,
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

/// بحث في رسايل الجروب.
class _SearchScreen extends StatefulWidget {
  final int convId;
  const _SearchScreen({required this.convId});
  @override
  State<_SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<_SearchScreen> {
  final q = TextEditingController();
  List rows = const [];
  bool busy = false;
  Future<void> run() async {
    final s = context.read<AppState>();
    final term = q.text.trim();
    if (term.isEmpty) return;
    setState(() => busy = true);
    try {
      final r = await s.api.sb
          .from('messages')
          .select('id,text,created_at,sender_id')
          .eq('conv_id', widget.convId)
          .eq('deleted', false)
          .ilike('text', '%$term%')
          .order('id', ascending: false)
          .limit(40);
      if (mounted) setState(() => rows = r);
    } catch (_) {
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: q,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => run(),
          decoration: InputDecoration(
            hintText: T('search_messages'),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
      body: busy
          ? const Center(child: DairaLoader())
          : ListView(
              children: rows
                  .map(
                    (m) => ListTile(
                      title: Text(
                        '${m['text'] ?? ''}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        fmtTime(m['created_at']),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

/// بحث في رسايل الجروب.

class _AddMembersSheet extends StatefulWidget {
  final int convId;
  const _AddMembersSheet({required this.convId});
  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  final TextEditingController q = TextEditingController();
  final Set<String> picked = {};
  List<dynamic> users = [];
  bool loading = true, busy = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String v) async {
    setState(() => loading = true);
    try {
      final r = await context.read<AppState>().api.searchPeople(v);
      if (mounted) setState(() => users = (r as List));
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  void _onQ(String v) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 350), () => _load(v));
    setState(() {});
  }

  Future<void> _add() async {
    if (picked.isEmpty || busy) return;
    setState(() => busy = true);
    final api = context.read<AppState>().api;
    var ok = 0;
    for (final id in picked.toList()) {
      try {
        await api.rpc('add_group_member', {
          'p_cid': widget.convId,
          'p_uid': id,
        });
        ok++;
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context, ok);
  }

  @override
  void dispose() {
    _t?.cancel();
    q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final h = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: h),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.78,
        decoration: BoxDecoration(
          color: t.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: t.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text(
                    T('add_members'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    arNum(picked.length),
                    style: TextStyle(
                      color: accentOn(context),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: q,
                onChanged: _onQ,
                decoration: InputDecoration(
                  hintText: T('search_name_or_user'),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: cardColorOf(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: loading
                  ? const Center(child: BlockWait(size: 30))
                  : users.isEmpty
                  ? Center(
                      child: Text(
                        T('no_results'),
                        style: TextStyle(color: t.hintColor),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: users.length,
                      itemBuilder: (c, i) {
                        final u = users[i];
                        final id = '${u['id']}';
                        final on = picked.contains(id);
                        final uname = (u['username'] ?? '') as String;
                        return ListTile(
                          onTap: () => setState(
                            () => on ? picked.remove(id) : picked.add(id),
                          ),
                          leading: Avatar(
                            photo: u['photo'],
                            name: '${u['name'] ?? ''}',
                            size: 42,
                          ),
                          title: Text(
                            '${u['name'] ?? ''}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: uname.isEmpty
                              ? null
                              : Text(
                                  '@$uname',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: t.hintColor,
                                  ),
                                ),
                          trailing: Icon(
                            on
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: on ? kSlate : t.hintColor,
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: primaryButtonStyle(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: picked.isEmpty || busy ? null : _add,
                  child: busy
                      ? const BlockWait(size: 20, color: kOnWhite)
                      : Text(
                          TP('add_n', {'n': arNum(picked.length)}),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
