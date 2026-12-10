import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';

/// Bell with an unread count. Opens the notifications list.
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});
  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  int n = 0;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final v = await context.read<AppState>().api.notifUnread();
      if (mounted) setState(() => n = v);
    } catch (_) {}
  }
  /// كل الأوقات بساعة 12/12 من نفس المكان.
  String _stamp(dynamic v) => fmtTime('${v ?? ''}');

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return IconButton(
      tooltip: s.t('notif_title'),
      icon: Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.notifications_none_rounded)),
      onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
        load();
      },
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>>? list;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myNotifications();
      if (mounted) setState(() { list = r; loading = false; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  Future<void> _open(Map<String, dynamic> n) async {
    final s = context.read<AppState>();
    if (n['read'] != true) {
      try { await s.api.notifRead((n['id'] as num).toInt()); } catch (_) {}
      if (mounted) setState(() => n['read'] = true);
    }
    if (n['kind'] == 'message') {
      final ref = '${n['ref'] ?? ''}';
      Map<String, dynamic>? conv;
      for (final c in s.convs) {
        if ('${c['id']}' == ref) { conv = Map<String, dynamic>.from(c); break; }
      }
      if (conv != null && mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: conv!)));
        s.refreshConvs();
      }
    }
  }

  Future<void> _readAll() async {
    final s = context.read<AppState>();
    try { await s.api.notifReadAll(); } catch (_) {}
    await load();
  }

  /// ضغطة مطولة على إشعار: مسح الإشعار ده لوحده، من غير خطوة تأكيد.
  Future<void> _deleteOne(Map<String, dynamic> n) async {
    final s = context.read<AppState>();
    final id = (n['id'] as num?)?.toInt();
    if (id == null) return;
    final pick = await showModalBottomSheet<bool>(context: context, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(
        leading: const Icon(Icons.delete_outline_rounded),
        title: Text(s.t('notif_delete')),
        onTap: () => Navigator.pop(c, true),
      ),
    ])));
    if (pick != true) return;
    try {
      await s.api.notifDelete(id);
      await load();
      if (mounted) toast(context, s.t('notif_deleted'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// مسح كل الإشعارات وسجلها مرة واحدة، من غير خطوة تأكيد.
  Future<void> _clearAll() async {
    final s = context.read<AppState>();
    try {
      await s.api.notifClear();
      await load();
      if (mounted) toast(context, s.t('notif_cleared'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  /// كل الأوقات بساعة 12/12 من نفس المكان.
  String _stamp(dynamic v) => fmtTime('${v ?? ''}');

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = list ?? const <Map<String, dynamic>>[];
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: floatingTabBar(context),
      appBar: AppBar(title: Text(s.t('notif_title')), actions: [
        if (items.any((e) => e['read'] != true))
          IconButton(tooltip: s.t('notif_read_all'), icon: const Icon(Icons.done_all_rounded), onPressed: _readAll),
        if (items.isNotEmpty)
          IconButton(tooltip: s.t('notif_clear_all'), icon: const Icon(Icons.delete_sweep_outlined), onPressed: _clearAll),
      ]),
      body: loading
          ? const Center(child: DairaLoader())
          : RefreshIndicator(onRefresh: load, child: items.isEmpty
              ? ListView(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 44), child: EmptyState(Icons.notifications_none_rounded, s.t('notif_empty')))])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, kTabBarListPad),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final n = items[i];
                    final unread = n['read'] != true;
                    final msg = n['kind'] == 'message';
                    return Card(
                      child: ListTile(
                        onTap: () => _open(n),
                        onLongPress: () => _deleteOne(n),
                        leading: Icon(msg ? Icons.chat_bubble_rounded : Icons.campaign_rounded,
                          color: msg ? kMint : kAmber, size: 24),
                        title: Text('${n['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14.5, color: unread ? null : Theme.of(context).hintColor,
                            fontWeight: unread ? FontWeight.w800 : FontWeight.w600)),
                        subtitle: Text('${n['body'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, height: 1.35, color: unread ? null : Theme.of(context).hintColor)),
                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(_stamp(n['created_at']), style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                          if (unread) Container(margin: const EdgeInsets.only(top: 6), width: 8, height: 8,
                            decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle)),
                        ]),
                      ));
                  }),
                ),
    );
  }
}
