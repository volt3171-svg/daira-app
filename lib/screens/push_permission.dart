import 'package:flutter/material.dart';
import '../api.dart';
import '../widgets.dart';
import '../glass_theme.dart';

Future<bool?> showPushPermission(BuildContext context, AppState s) =>
    showGlassDialog<bool>(
      context: context,
      builder: (_) => PushPermissionDialog(state: s),
    );

class PushPermissionDialog extends StatelessWidget {
  const PushPermissionDialog({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => DairaDialog(
    title: state.t('push_prompt_title'),
    body: state.t('push_prompt_body'),
    cancelLabel: state.t('push_prompt_later'),
    confirmLabel: state.t('push_prompt_allow'),
  );
}
