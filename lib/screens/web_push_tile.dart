import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api.dart';
import '../push_web.dart';
import '../strings.dart';

/// كارت إشعارات المتصفح في الإعدادات: بيبان على الويب بس.
class WebPushTile extends StatefulWidget {
  const WebPushTile({super.key});

  @override
  State<WebPushTile> createState() => _WebPushTileState();
}

class _WebPushTileState extends State<WebPushTile> {
  String _state = 'loading';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await webPushState();
    if (mounted) setState(() => _state = s);
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final session = Supabase.instance.client.auth.currentSession;
    final uid = context.read<AppState>().api.uid;
    String next;
    if (_state == 'subscribed' || _state == 'granted') {
      next = await webPushDisable(kSupabaseUrl, kSupabaseKey, session?.accessToken ?? '');
    } else {
      next = await webPushEnable(kSupabaseUrl, kSupabaseKey, session?.accessToken ?? '', uid ?? '');
    }
    if (!mounted) return;
    setState(() {
      _state = next;
      _busy = false;
    });
    if (next == 'error' || next.startsWith('error_')) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(T('web_push_error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final on = _state == 'subscribed' || _state == 'granted';
    String sub;
    switch (_state) {
      case 'need_install':
        sub = T('web_push_need_install');
        break;
      case 'unsupported':
        sub = T('web_push_unsupported');
        break;
      case 'denied':
        sub = T('web_push_denied');
        break;
      case 'loading':
        sub = '';
        break;
      default:
        sub = on ? T('web_push_on') : T('web_push_off');
    }
    final canAct = _state != 'unsupported' && _state != 'need_install' && _state != 'loading' && _state != 'denied';
    return ListTile(
      leading: Icon(on ? Icons.notifications_active_outlined : Icons.notifications_outlined),
      title: Text(T('web_push_title'), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
      subtitle: sub.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(sub, style: TextStyle(fontSize: 12.5, color: t.hintColor)),
            ),
      trailing: !canAct
          ? null
          : _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : TextButton(onPressed: _toggle, child: Text(on ? T('web_push_turn_off') : T('web_push_turn_on'))),
    );
  }
}
