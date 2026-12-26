import '../calls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';
import 'people.dart';
import 'profile.dart';
import '../glass_theme.dart';

const _chatNotificationKinds = {'message', 'group_message', 'group_mention'};

String _stampOf(dynamic v) => fmtTime('${v ?? ''}');

/// الشارة بتتحط جنب اسم صاحب الإشعار جوه النص نفسه، من غير أي تغيير في الكلام.
Widget _notifText(
  String text, {
  required Map<String, dynamic>? actor,
  TextStyle? style,
  int maxLines = 1,
}) {
  final name = '${actor?['name'] ?? ''}'.trim();
  final kind = '${actor?['verified_kind'] ?? ''}'.trim();
  final at = (name.isEmpty || kind.isEmpty) ? -1 : text.indexOf(name);
  if (at < 0) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: text.substring(0, at)),
        TextSpan(text: name),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 3),
            child: VerifiedBadge(kind: kind, size: 13, pad: 4),
          ),
        ),
        TextSpan(text: text.substring(at + name.length)),
      ],
    ),
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: style,
  );
}

/// سطر الإشعار — عام عشان يترندر في الاختبار ونتأكد من الشارة بعيننا.
class NotificationTile extends StatelessWidget {
  final Map<String, dynamic> n;
  final bool unread;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const NotificationTile({
    super.key,
    required this.n,
    required this.unread,
    required this.onTap,
    required this.onLongPress,
  });
  @override
  Widget build(BuildContext context) {
    final msg = _chatNotificationKinds.contains(n['kind']);
    final actor = n['actor'] is Map
        ? Map<String, dynamic>.from(n['actor'] as Map)
        : null;
    return Card(
      child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        leading: Icon(
          msg ? Icons.chat_bubble_rounded : Icons.campaign_rounded,
          color: msg ? accentNow : kAmber,
          size: 24,
        ),
        title: _notifText(
          '${n['title'] ?? ''}',
          actor: actor,
          style: TextStyle(
            fontSize: 14.5,
            color: unread ? null : Theme.of(context).hintColor,
            fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        subtitle: _notifText(
          '${n['body'] ?? ''}',
          actor: actor,
          maxLines: 2,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.35,
            color: unread ? null : Theme.of(context).hintColor,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _stampOf(n['created_at']),
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).hintColor,
              ),
            ),
            if (unread)
              Container(
                margin: const EdgeInsets.only(top: 6),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accentNow,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Use the signed-in API to resolve the chat; the payload alone never grants access.
Future<bool> openNotification(
  NavigatorState navigator,
  AppState state,
  Map<String, dynamic> notification, {
  required bool Function() stillActive,
}) async {
  final kind = notification['kind'];
  final ref = '${notification['ref'] ?? ''}';
  final notifId = int.tryParse('${notification['id'] ?? ''}');
  if (notifId != null) {
    try {
      await state.api.notifRead(notifId).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }
  Widget? page;
  if (_chatNotificationKinds.contains(kind)) {
    final id = int.tryParse(ref);
    Map<String, dynamic>? conv;
    if (id != null && id > 0 && stillActive()) {
      try {
        conv = await state.api.conv(id).timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    if (conv != null) page = ChatScreen(conv: conv);
  } else if (kind == 'friend_request') {
    page = const PeopleScreen();
  } else if (kind == 'friend_accepted' &&
      RegExp(r'^[0-9a-f-]{36}$').hasMatch(ref)) {
    page = UserProfileScreen(userId: ref);
  } else if (kind == 'call' && RegExp(r'^[0-9a-f-]{36}$').hasMatch(ref)) {
    // دوس على إشعار مكالمة: بيفتح شاشة الرنين لو المكالمة لسه بترن.
    try {
      final row = await state.api.sb
          .from('calls')
          .select()
          .eq('id', ref)
          .maybeSingle();
      if (row != null &&
          '${row['status']}' == 'ringing' &&
          '${row['callee']}' == state.api.uid) {
        page = IncomingCallScreen(call: Map<String, dynamic>.from(row));
      }
    } catch (_) {}
  }
  if (page == null || !navigator.mounted || !stillActive()) return false;
  navigator.push(MaterialPageRoute(builder: (_) => page!));
  return true;
}

/// Bell with an unread count. Opens the notifications list.
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});
  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  int n = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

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
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text('$n'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
      onPressed: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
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
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myNotifications();
      if (mounted)
        setState(() {
          list = r;
          loading = false;
        });
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        toast(context, s.err(e), kind: ToastKind.error);
      }
    }
  }

  Future<void> _open(Map<String, dynamic> n) async {
    final s = context.read<AppState>();
    final uid = s.api.uid;
    await openNotification(
      Navigator.of(context),
      s,
      n,
      stillActive: () => mounted && s.api.uid == uid,
    );
    if (mounted) await load();
  }

  Future<void> _readAll() async {
    final s = context.read<AppState>();
    try {
      await s.api.notifReadAll();
    } catch (_) {}
    await load();
  }

  /// ضغطة مطولة على إشعار: مسح الإشعار ده لوحده، من غير خطوة تأكيد.
  Future<void> _deleteOne(Map<String, dynamic> n) async {
    final s = context.read<AppState>();
    final id = (n['id'] as num?)?.toInt();
    if (id == null) return;
    final pick = await showGlassSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
              child: DairaSheetRow(
                icon: Icons.delete_outline_rounded,
                label: s.t('notif_delete'),
                danger: true,
                onTap: () => Navigator.pop(c, true),
              ),
            ),
          ],
        ),
      ),
    );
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
      appBar: AppBar(
        title: Text(s.t('notif_title')),
        actions: [
          if (items.any((e) => e['read'] != true))
            IconButton(
              tooltip: s.t('notif_read_all'),
              icon: const Icon(Icons.done_all_rounded),
              onPressed: _readAll,
            ),
          if (items.isNotEmpty)
            IconButton(
              tooltip: s.t('notif_clear_all'),
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAll,
            ),
        ],
      ),
      body: loading
          ? const Center(child: DairaLoader())
          : RefreshIndicator(
              onRefresh: load,
              child: items.isEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 44),
                          child: EmptyState(
                            Icons.notifications_none_rounded,
                            s.t('notif_empty'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        12,
                        12,
                        kTabBarListPad,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final n = items[i];
                        return NotificationTile(
                          n: n,
                          unread: n['read'] != true,
                          onTap: () => _open(n),
                          onLongPress: () => _deleteOne(n),
                        );
                      },
                    ),
            ),
    );
  }
}
