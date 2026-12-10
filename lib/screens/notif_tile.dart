import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../widgets.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:provider/provider.dart';
import '../api.dart';
import '../push.dart';
import '../strings.dart';
import '../ink_switch.dart';

/// Settings row that shows the real notification state and lets the user turn it on.
class NotifTile extends StatefulWidget {
  const NotifTile({super.key});
  @override
  State<NotifTile> createState() => _NotifTileState();
}

class _NotifTileState extends State<NotifTile> {
  bool on = false;
  bool busy = true;
  String note = '';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (kIsWeb) {
      if (mounted) setState(() { busy = false; on = false; note = 'web'; });
      return;
    }
    try {
      final st = await ph.Permission.notification.status;
      var granted = st.isGranted;
      String n = '';
      if (st.isPermanentlyDenied) {
        n = 'blocked';
      } else if (!granted) {
        n = 'off';
      }
      if (granted) {
        final t = await FirebaseMessaging.instance.getToken();
        if (t != null && t.isNotEmpty) {
          final s = context.read<AppState>();
          try {
            await s.api.registerDevice(t);
          } catch (_) {}
        } else {
          granted = false;
          n = 'off';
        }
      }
      if (mounted) setState(() { busy = false; on = granted; note = n; });
    } catch (_) {
      if (mounted) setState(() { busy = false; on = false; note = 'off'; });
    }
  }

  Future<void> _turnOn() async {
    setState(() => busy = true);
    final s = context.read<AppState>();
    try {
      await initPush(s.api);
      var st = await ph.Permission.notification.status;
      if (st.isDenied) st = await ph.Permission.notification.request();
      if (st.isGranted) {
        final t = await FirebaseMessaging.instance.getToken();
        if (t != null && t.isNotEmpty) await s.api.registerDevice(t);
      } else if (st.isPermanentlyDenied || st.isDenied) {
        await ph.openAppSettings();
      }
    } catch (_) {}
    await _refresh();
  }

  Future<void> _turnOff() async {
    setState(() => busy = true);
    try {
      await ph.openAppSettings();
    } catch (_) {}
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final sub = note == 'blocked'
        ? T('closed_by_phone')
        : on
            ? T('notif_on_sub')
            : T('closed_f');
    return ListTile(
      leading: Icon(on ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
          color: on ? kMint : Theme.of(context).hintColor),
      title: Text(s.t('notif_title')),
      subtitle: busy ? const Text('...') : Text(sub, maxLines: 2, style: const TextStyle(fontSize: 12)),
      trailing: InkSwitch(scale: kInkSwitchRowScale, value: on, onChanged: busy ? null : (v) => v ? _turnOn() : _turnOff()),
    );
  }
}
