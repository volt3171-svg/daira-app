import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';
import 'people.dart';
import 'groups.dart';
import 'notifications.dart';
import '../strings.dart';

/// قايمة المحادثات: محادثات / مجموعات، صفوف بصور واسم وآخر رسالة ووقت وعدّاد.
class ChatsTab2 extends StatefulWidget {
  const ChatsTab2({super.key});
  @override
  State<ChatsTab2> createState() => _ChatsTab2State();
}

class _ChatsTab2State extends State<ChatsTab2> {
  int seg = 0; // 0 محادثات · 1 مجموعات

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final list = s.convs.where((c) => seg == 0 ? c['type'] != 'group' : c['type'] == 'group').toList();
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(T('chats')), actions: [
        IconButton(tooltip: T('groups_word'), icon: const Icon(Icons.groups_rounded), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsTab()))),
        const NotifBell(), const SizedBox(width: 6)]),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: SizedBox(
        width: 58,
        height: 58,
        child: Material(
          color: kMint,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserSearchScreen())),
            child: const Center(child: Icon(Icons.edit_rounded, color: kInk, size: 24)),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: s.refreshConvs,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 96),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                _pill(context, T('chats_word'), seg == 0, () => setState(() => seg = 0)),
                const SizedBox(width: 8),
                _pill(context, T('group_plural'), seg == 1, () => setState(() => seg = 1)),
              ]),
            ),
            if (list.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: EmptyState(Icons.chat_bubble_outline_rounded, s.t('no_chats')))
            else
              ...list.map((c) {
                final last = c['last'];
                final unread = (c['unread'] ?? 0) as int;
                final preview = last == null
                    ? ''
                    : ((last['image'] != null && '${last['text'] ?? ''}'.isEmpty) ? s.t('photo_msg') : '${last['text'] ?? ''}');
                final group = c['type'] == 'group';
                return Column(children: [
                  InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(c)))).then((_) => s.refreshConvs()),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${c['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(preview.isEmpty ? (group ? T('start_chat_in_group') : s.t('no_messages')) : preview,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13.5, color: t.hintColor)),
                          ]),
                        ),
                        const SizedBox(width: 10),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(fmtTime(last?['created_at']), style: TextStyle(fontSize: 11.5, color: t.hintColor)),
                          const SizedBox(height: 8),
                          if (unread > 0)
                            Container(
                              constraints: const BoxConstraints(minWidth: 22),
                              height: 22,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: const BoxDecoration(color: kMint, shape: BoxShape.circle),
                              child: Text(arNum(unread), style: const TextStyle(color: kInk, fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                        ]),
                        const SizedBox(width: 10),
                        group
                            ? GroupAvatar(photo: c['photo'], kind: c['kind'], name: '${c['name'] ?? ''}', size: 52)
                            : Avatar(photo: c['photo'], name: '${c['name'] ?? ''}', size: 52),
                      ]),
                    ),
                  ),
                  Padding(padding: const EdgeInsets.only(right: 78, left: 16), child: Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.5))),
                ]);
              }),
          ],
        ),
      ),
    );
  }

  Widget _pill(BuildContext c, String label, bool on, VoidCallback tap) {
    final t = Theme.of(c);
    final hair = t.dividerColor.withValues(alpha: 0.6);
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: on ? kMint.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: on ? kMint.withValues(alpha: 0.5) : hair),
        ),
        child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800,
            color: on ? kMintText : t.hintColor)),
      ),
    );
  }
}
