import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import 'profile.dart' show UserProfileScreen;

/// الضغط على أي أفاتار في التطبيق بيفتح بروفايل صاحبها (نسخة الزائر).
/// أفاتارك إنت مش بتفتح حاجة — البروفايل بتاعك في تاب «حسابي».
void openUserProfile(BuildContext context, Object? id) {
  final uid = id == null ? '' : '$id'.trim();
  if (uid.isEmpty || uid == 'null') return;
  final me = context.read<AppState>().me;
  if (me != null && '${me['id']}' == uid) return;
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => UserProfileScreen(userId: uid)),
  );
}
