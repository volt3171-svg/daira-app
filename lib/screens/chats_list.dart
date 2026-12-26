import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'message_context_menu.dart';
import 'chat.dart';
import 'open_profile.dart';
import 'people.dart';
import 'groups.dart';
import 'notifications.dart';
import '../strings.dart';
import '../glass_theme.dart';

/// قايمة المحادثات: محادثات / مجموعات، صفوف بصور واسم وآخر رسالة ووقت وعدّاد.
class ChatsTab2 extends StatefulWidget {
  const ChatsTab2({super.key});
  @override
  State<ChatsTab2> createState() => _ChatsTab2State();
}

/// مكان الزر العايم فوق الشريط الزجاجي (شمال، فوق الكبسولة).
class _AboveBarFab extends FloatingActionButtonLocation {
  const _AboveBarFab();
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry g) {
    final y =
        g.scaffoldSize.height -
        GlassTabBar.totalHeight -
        g.floatingActionButtonSize.height -
        6;
    return Offset(16, y);
  }
}

class _ChatsTab2State extends State<ChatsTab2> {
  int seg = 0; // 0 محادثات · 1 مجموعات
  final _q = TextEditingController();
  final _focus = FocusNode();
  static const _assistantId = 'a11a50f0-0000-4000-8000-000000000001';

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _isAssistant(Map c) => '${c['other_id'] ?? ''}' == _assistantId;
  // محادثة فردية مفيهاش الطرف التاني (سابها أو اتحذف حسابه).
  bool _gone(Map c) => c['type'] != 'group' && c['other_id'] == null;
  String _name(Map c) {
    final n = '${c['name'] ?? ''}'.trim();
    return _gone(c) && n.isEmpty ? T('former_user') : n;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _q.text.trim();
    var list = s.convs
        .where((c) => seg == 0 ? c['type'] != 'group' : c['type'] == 'group')
        .toList();
    if (q.isNotEmpty) list = list.where((c) => _name(c).contains(q)).toList();
    final pinned =
        list
            .where(
              (c) => (seg == 0 && _isAssistant(c)) || c['pinned_at'] != null,
            )
            .toList()
          ..sort(
            (a, b) => (_isAssistant(b) ? 1 : 0) - (_isAssistant(a) ? 1 : 0),
          );
    final rest = list.where((c) => !pinned.contains(c)).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(T('chats')),
        actions: [
          IconButton(
            tooltip: T('groups_word'),
            icon: const Icon(Icons.groups_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GroupsTab()),
            ),
          ),
          const NotifBell(),
          const SizedBox(width: 6),
        ],
      ),
      // الزر الأخضر فوق الشريط الزجاجي مش وراه
      floatingActionButtonLocation: const _AboveBarFab(),
      // بتبحث؟ الزر بيختفي عشان ما يغطّيش الفراغ ولا نص الحالة الفاضية
      floatingActionButton:
          (_focus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0)
          ? null
          : GlassSquareButton(
              icon: Icons.add_comment_rounded,
              size: 58,
              radius: 18,
              iconSize: 26,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserSearchScreen()),
              ),
            ),
      // البحث والتبديل ثابتين تحت الهيدر: مش بيسحبوا مع القايمة ولا بيتحركوا مع الكيبورد
      body: SoftLayer(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: _search(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _segmented(context),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: s.refreshConvs,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (list.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 92),
                            child: EmptyState(
                              Icons.chat_bubble_outline_rounded,
                              s.t('no_chats'),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: kTabBarListPad),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            if (pinned.isNotEmpty) ...[
                              _section(context, T('pinned_sec')),
                              ...pinned.map((c) => _row(context, s, c)),
                            ],
                            if (rest.isNotEmpty) ...[
                              if (pinned.isNotEmpty)
                                _section(context, T('latest_sec')),
                              ...rest.map((c) => _row(context, s, c)),
                            ],
                          ]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _menu(BuildContext context, AppState s, Map c) async {
    final pinnedNow = c['pinned_at'] != null;
    final isDm = c['type'] != 'group';
    final box = context.findRenderObject() as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final pick = await showMessageContextMenu(
      context,
      anchor: rect,
      bubble: _row(context, s, c, menu: false, lifted: true),
      custom: [
        ContextMenuItem(
          pinnedNow ? Icons.push_pin_outlined : Icons.push_pin_rounded,
          pinnedNow ? T('unpin_chat') : T('pin_chat'),
          'pin',
        ),
        if (isDm)
          ContextMenuItem(
            Icons.delete_outline_rounded,
            T('clear_chat'),
            'clear',
            danger: true,
          ),
      ],
    );
    if (pick == null || !context.mounted) return;
    final id = (c['id'] as num).toInt();
    if (pick == 'pin') {
      final count = s.convs.where((x) => x['pinned_at'] != null).length;
      if (!pinnedNow && count >= 3) {
        toast(context, T('pin_limit'));
        return;
      }
      try {
        await s.api.rpc('set_chat_pin', {'p_conv': id, 'p_pin': !pinnedNow});
        await s.refreshConvs();
      } catch (e) {
        if (context.mounted)
          toast(
            context,
            '$e'.contains('pin_limit') ? T('pin_limit') : s.err(e),
            kind: ToastKind.error,
          );
      }
      return;
    }
    final yes = await showGlassDialog<bool>(
      context: context,
      builder: (d) => DairaDialog(
        title: T('clear_chat_q'),
        body: T('clear_chat_body'),
        cancelLabel: s.t('cancel'),
        confirmLabel: T('clear_chat'),
        danger: true,
      ),
    );
    if (yes != true) return;
    try {
      await s.api.rpc('clear_chat', {'p_conv': id});
      await s.refreshConvs();
      if (context.mounted)
        toast(context, T('clear_chat_done'), kind: ToastKind.done);
    } catch (e) {
      if (context.mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Widget _section(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 2),
    child: Text(
      label,
      style: TextStyle(
        fontFamily: kHeadFont,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).hintColor,
      ),
    ),
  );

  Widget _row(
    BuildContext context,
    AppState s,
    Map c, {
    bool menu = true,
    bool lifted = false,
  }) {
    final t = Theme.of(context);
    final last = c['last'];
    final unread = (c['unread'] ?? 0) as int;
    final group = c['type'] == 'group';
    final gone = _gone(c);
    final name = _name(c);
    final hasLast = last != null;
    final text = '${last?['text'] ?? ''}'.trim();
    // آخر رسالة: نصها لو ليها نص، وإلا نوعها (صورة/ملف/ستيكر/صوت)،
    // وأي رسالة مفيهاش نص ولا مرفق (زي رسايل النظام) تبان «رسالة» مش فاضية.
    final photoOnly = hasLast && text.isEmpty && last['image'] != null;
    final fileOnly =
        hasLast && text.isEmpty && !photoOnly && last['file'] != null;
    final stickerOnly =
        hasLast &&
        text.isEmpty &&
        !photoOnly &&
        !fileOnly &&
        last['sticker'] != null;
    final voiceOnly =
        hasLast &&
        text.isEmpty &&
        !photoOnly &&
        !fileOnly &&
        !stickerOnly &&
        last['voice_ms'] != null;
    final preview = !hasLast
        ? ''
        : text.isNotEmpty
        ? text
        : photoOnly
        ? s.t('photo_msg')
        : fileOnly
        ? s.t('file')
        : stickerOnly
        ? s.t('sticker_word')
        : voiceOnly
        ? T('voice_msg')
        : s.t('message');
    final mine =
        hasLast &&
        '${last['sender_name'] ?? ''}' == '${s.me?['name'] ?? '\u0000'}';
    final dim = t.hintColor;
    final Widget avatar = gone
        ? Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.colorScheme.surfaceContainerHighest,
            ),
            child: Icon(Icons.person_off_outlined, color: dim, size: 22),
          )
        : group
        ? GroupAvatar(photo: c['photo'], kind: c['kind'], name: name, size: 50)
        : Avatar(
            photo: c['photo'],
            name: name,
            size: 50,
            onTap: () => openUserProfile(context, c['other_id']),
          );
    return Builder(
      builder: (rowCtx) => InkWell(
        onLongPress: (_isAssistant(c) || !menu)
            ? null
            : () => _menu(rowCtx, s, c),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(c)),
          ),
        ).then((_) => s.refreshConvs()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Hero(tag: 'cv-${c['id']}', child: avatar),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    nameWithBadge(
                      name,
                      kind: '${c['verified_kind'] ?? ''}',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: unread > 0
                            ? FontWeight.w800
                            : FontWeight.w700,
                        color: gone ? dim : null,
                      ),
                    ),
                    if (!lifted) const SizedBox(height: 3),
                    if (!lifted)
                      Row(
                        children: [
                          if (mine)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 4),
                              child: Icon(
                                Icons.done_rounded,
                                size: 14,
                                color: dim,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              preview.isEmpty
                                  ? (group
                                        ? T('start_chat_in_group')
                                        : s.t('no_messages'))
                                  : preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: dim),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (!lifted) const SizedBox(width: 8),
              if (!lifted)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (c['pinned_at'] != null)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: dim,
                            ),
                          ),
                        Text(
                          fmtTime(last?['created_at']),
                          style: TextStyle(
                            fontSize: 11,
                            color: unread > 0 ? accentOn(context) : dim,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    CountBadge(count: unread, height: 19),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  // شريط بحث واحد بعرض الصفحة: الأيقونة جواه، مفيش إطار جوه إطار،
  // والضغط في أي حتة منه بيفوّسه ويفتح الكيبورد وبيبان إنه شغال.
  Widget _search(BuildContext context) {
    final t = Theme.of(context);
    final on = _focus.hasFocus;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerHighest.withValues(
            alpha: on ? 0.8 : 0.5,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: on ? accentOn(context) : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: on ? accentOn(context) : t.hintColor,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _q,
                focusNode: _focus,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 14),
                cursorColor: accentOn(context),
                cursorWidth: 2,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: on ? null : T('search_chats'),
                  hintStyle: TextStyle(color: t.hintColor, fontSize: 14),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_q.text.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _q.clear();
                  setState(() {});
                },
                child: Icon(Icons.close_rounded, size: 18, color: t.hintColor),
              ),
          ],
        ),
      ),
    );
  }

  Widget _segmented(BuildContext context) {
    final t = Theme.of(context);
    Widget seg0(String label, bool on, VoidCallback tap) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on
                ? accentOn(context).withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: on ? accentOn(context) : t.hintColor,
            ),
          ),
        ),
      ),
    );
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          seg0(
            T('chats_word'),
            this.seg == 0,
            () => setState(() => this.seg = 0),
          ),
          seg0(
            T('group_plural'),
            this.seg == 1,
            () => setState(() => this.seg = 1),
          ),
        ],
      ),
    );
  }
}
