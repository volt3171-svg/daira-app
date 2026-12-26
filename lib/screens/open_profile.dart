import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import 'profile_home.dart' show ProfileHome;

/// الضغط على أي أفاتار في التطبيق بيفتح بروفايل صاحبها (نسخة الزائر).
/// أفاتارك إنت مش بتفتح حاجة — البروفايل بتاعك في تاب «حسابي».
void openUserProfile(BuildContext context, Object? id) {
  final uid = id == null ? '' : '$id'.trim();
  if (uid.isEmpty || uid == 'null') return;
  final me = context.read<AppState>().me;
  if (me != null && '${me['id']}' == uid) return;
  // نفس شاشة «حسابي» بالظبط بس في وضع الزائر (من غير جير/تعديل/مشاركة/دعوة).
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ProfileHome(userId: uid)),
  );
}
