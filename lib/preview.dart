import 'package:flutter/material.dart';
import 'widgets.dart';
import 'screens/friend_profile.dart';

// هارنس عرض بس: شكل بروفايل الصديق ببيانات ثابتة على ٣٦٠ بكسل، غامق وفاتح،
// وحالة اسم ويوزر طويلين عشان نتأكد إن مفيش حاجة بتطلع بره أو بتتداخل.
void main() => runApp(const _P());

const Map<String, dynamic> _u = {
  'name': 'SB4RTx',
  'username': 'sb4rtx',
  'city': 'اجهور الكبري',
  'bio': '',
  'verified_kind': 'owner',
  'plan': 'plus',
  'points': 1240,
  'friends_count': 18,
  'created_at': '2026-03-14T10:00:00Z',
};

const Map<String, dynamic> _long = {
  'name': 'محمد عبد الرحمن السيد',
  'username': 'mohamed_abdelrahman',
  'city': 'المحلة الكبرى',
  'bio': '',
  'verified_kind': 'verified',
  'plan': 'pro',
  'points': 12400,
  'friends_count': 138,
  'created_at': '2026-01-04T10:00:00Z',
};

class _P extends StatelessWidget {
  const _P();
  @override
  Widget build(BuildContext context) {
    Widget one(Brightness b, String label, Map<String, dynamic> u) => SizedBox(
          width: 360,
          height: 720,
          child: Theme(
            data: buildTheme(b, step: b == Brightness.dark ? 2 : 0),
            child: Builder(builder: (c) {
              final dark = b == Brightness.dark;
              final body = FriendProfileView(u: u, style: FriendProfileStyle.visitor, onMessage: () {}, onShare: () {});
              return Directionality(
                textDirection: TextDirection.rtl,
                child: Column(children: [
                  Container(
                    width: double.infinity,
                    color: dark ? const Color(0xFF111827) : const Color(0xFFE9EDF3),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(label, textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? [const Color(0xFF0B1220), const Color(0xFF16233A)]
                              : [const Color(0xFFF4F7FC), const Color(0xFFE4ECF7)],
                        ),
                      ),
                      child: body,
                    ),
                  ),
                ]),
              );
            }),
          ),
        );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0B1220),
        body: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            one(Brightness.dark, 'غامق · 360', _u),
            one(Brightness.light, 'فاتح (زجاج) · 360', _u),
            one(Brightness.dark, 'اسم ويوزر طويلين · 360', _long),
          ]),
        ),
      ),
    );
  }
}
