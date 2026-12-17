import 'package:flutter/material.dart';
import '../api.dart';
import '../widgets.dart';
import '../glass_theme.dart';

Future<bool?> showPushPermission(BuildContext context, AppState s) =>
    showGlassDialog<bool>(context: context, builder: (_) => PushPermissionDialog(state: s));

class PushPermissionDialog extends StatelessWidget {
  const PushPermissionDialog({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AlertDialog(
        icon: const Icon(Icons.notifications_outlined),
        title: Text(state.t('push_prompt_title'), style: const TextStyle(
          fontFamily: kHeadFont, fontSize: 24, fontWeight: FontWeight.w800, height: 1.2,
        )),
        content: Text(state.t('push_prompt_body')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(state.t('push_prompt_later'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(state.t('push_prompt_allow'))),
        ],
      );
}
