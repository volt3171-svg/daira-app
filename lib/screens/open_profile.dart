import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../widgets.dart' show gTab;
import 'profile_home.dart' show ProfileHome;

/// ترتيب تاب «حسابي» في الشريط السفلي.
const int kProfileTabIndex = 4;

/// الضغط على اسم أو صورة أي حد في التطبيق (بوست، تعليق، رسالة) بيفتح بروفايله.
/// حد تاني = بروفايل الزائر. إنت نفسك = تاب «حسابي».
/// حساب موقوف/متمسوح مالوش صف، فالشاشة بتقفل برسالة صغيرة.
void openUserProfile(BuildContext context, Object? id) {
  final uid = id == null ? '' : '$id'.trim();
  if (uid.isEmpty || uid == 'null') return;
  final me = context.read<AppState>().me;
  if (me != null && '${me['id']}' == uid) {
    // بوستك إنت: نقفل أي شيت مفتوح ونروح لتاب «حسابي».
    Navigator.of(context).popUntil((r) => r.isFirst);
    gTab.value = kProfileTabIndex;
    return;
  }
  // نفس شاشة «حسابي» بالظبط بس في وضع الزائر (من غير جير/تعديل/مشاركة/دعوة).
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ProfileHome(userId: uid)),
  );
}
