import 'package:flutter/material.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import '../strings.dart';

/// تصميم بلوك بيانات الحساب في شاشة «حسابي».
/// 0 = الشكل الحالي (سطور مبعثرة)، و1/2/3 = تصاميم معاينة للاختيار.
int kProfileInfoDesign = 2;

/// بلوك واحد بيرتّب: المعرّف @، المدرسة، المنطقة، والنبذة.
/// البايو اللاتيني بس بيتعرض LTR ومحاذاة شمال، والمختلط عربي يفضل RTL.
bool bioIsLatin(String s) => s.trim().isNotEmpty && !RegExp(r'[\u0600-\u06FF]').hasMatch(s);

class ProfileInfoDesign extends StatelessWidget {
  final int design;
  final String username;
  final String school;
  final String city;
  final String bio;
  final VoidCallback onUsername;
  final VoidCallback onMap;

  const ProfileInfoDesign({
    super.key,
    required this.design,
    required this.username,
    required this.school,
    required this.city,
    required this.bio,
    required this.onUsername,
    required this.onMap,
  });

  @override
  Widget build(BuildContext context) {
    switch (design) {
      case 1:
        return _LabelledCard(username: username, school: school, city: city, bio: bio, onUsername: onUsername, onMap: onMap);
      case 2:
        return _Chips(username: username, school: school, city: city, bio: bio, onUsername: onUsername, onMap: onMap);
      default:
        return _IdCard(username: username, school: school, city: city, bio: bio, onUsername: onUsername, onMap: onMap);
    }
  }
}

// ---------------------------------------------------------------------------
// ١) كارت واحد بصفوف مسمّاة: كل معلومة ليها أيقونة واسم صغير والقيمة جانبها.
// ---------------------------------------------------------------------------
class _LabelledCard extends StatelessWidget {
  final String username, school, city, bio;
  final VoidCallback onUsername, onMap;
  const _LabelledCard({required this.username, required this.school, required this.city, required this.bio, required this.onUsername, required this.onMap});

  Widget _row(BuildContext c, IconData icon, String label, String value, {VoidCallback? onTap, bool ltr = false, Widget? trailing}) {
    final t = Theme.of(c);
    final a = accentOn(c);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: a.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, size: 16, color: a)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: t.hintColor)),
            const SizedBox(height: 1),
            Text(value, textDirection: ltr ? TextDirection.ltr : null, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ]),
          const Spacer(),
          if (trailing != null) trailing,
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final a = accentOn(context);
    final rows = <Widget>[
      _row(context, Icons.alternate_email_rounded, T('username_word'), username.isEmpty ? T('set_username') : '@$username',
          onTap: onUsername, ltr: username.isNotEmpty, trailing: Icon(Icons.edit_rounded, size: 15, color: a)),
      if (school.isNotEmpty) _row(context, Icons.school_rounded, T('school_word'), school),
      if (city.isNotEmpty) _row(context, Icons.place_rounded, T('area_word'), city, onTap: onMap,
          trailing: Icon(Icons.north_east_rounded, size: 14, color: t.hintColor)),
    ];
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 1, thickness: 0.6, indent: 46, color: Colors.white.withValues(alpha: 0.07)),
          rows[i],
        ],
        if (bio.isNotEmpty) ...[
          Divider(height: 1, thickness: 0.6, indent: 46, color: Colors.white.withValues(alpha: 0.07)),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 30, height: 30, decoration: BoxDecoration(color: a.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(9)),
                  child: Icon(Icons.notes_rounded, size: 16, color: a)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(T('bio_word'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: t.hintColor)),
                const SizedBox(height: 3),
                Text(bio, maxLines: 3, overflow: TextOverflow.ellipsis,
                    textDirection: bioIsLatin(bio) ? TextDirection.ltr : null,
                    textAlign: bioIsLatin(bio) ? TextAlign.left : null,
                    style: TextStyle(fontSize: 13, height: 1.5, color: t.hintColor)),
              ])),
            ]),
          ),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// ٢) شارات: المعرّف في بادج، والمدرسة والمنطقة في شارتين جنب بعض، والنبذة في لوحة.
// ---------------------------------------------------------------------------
class _Chips extends StatelessWidget {
  final String username, school, city, bio;
  final VoidCallback onUsername, onMap;
  const _Chips({required this.username, required this.school, required this.city, required this.bio, required this.onUsername, required this.onMap});

  Widget _chip(BuildContext c, IconData icon, String text, {VoidCallback? onTap}) {
    final t = Theme.of(c);
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(color: cardColorOf(c), borderRadius: BorderRadius.circular(99),
            border: Border.all(
                color: Theme.of(c).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.07),
                width: 0.8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: t.hintColor),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final a = accentOn(context);
    return Column(children: [
      // المعرّف نص عادي: من غير إطار ولا قلم — التعديل من زرار «تعديل» تحت.
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onUsername,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(username.isEmpty ? T('set_username') : '@$username',
              textDirection: username.isEmpty ? null : TextDirection.ltr,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
                  color: username.isEmpty ? a : null, letterSpacing: 0.2)),
        ),
      ),
      if (school.isNotEmpty || city.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          if (school.isNotEmpty) _chip(context, Icons.school_rounded, school),
          if (city.isNotEmpty) _chip(context, Icons.place_rounded, city, onTap: onMap),
        ]),
      ],
      if (bio.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
          decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.07),
                  width: 0.8)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.format_quote_rounded, size: 18, color: a.withValues(alpha: 0.9)),
            const SizedBox(width: 6),
            Expanded(child: Text(bio, maxLines: 3, overflow: TextOverflow.ellipsis,
                textDirection: bioIsLatin(bio) ? TextDirection.ltr : null,
                textAlign: bioIsLatin(bio) ? TextAlign.left : null,
                style: TextStyle(fontSize: 13, height: 1.5, color: t.hintColor))),
          ]),
        ),
      ],
    ]);
  }
}

// ---------------------------------------------------------------------------
// ٣) كارت هوية: هيدر فيه المعرّف، وتحته خانتين (المدرسة | المنطقة)، وبعدين النبذة.
// ---------------------------------------------------------------------------
class _IdCard extends StatelessWidget {
  final String username, school, city, bio;
  final VoidCallback onUsername, onMap;
  const _IdCard({required this.username, required this.school, required this.city, required this.bio, required this.onUsername, required this.onMap});

  Widget _cell(BuildContext c, IconData icon, String label, String value, {VoidCallback? onTap}) {
    final t = Theme.of(c);
    final a = accentOn(c);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(children: [
            Icon(icon, size: 17, color: a),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: t.hintColor)),
            const SizedBox(height: 2),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final a = accentOn(context);
    final hair = Colors.white.withValues(alpha: 0.08);
    return GlassPanel(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(children: [
        Row(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(color: a.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.alternate_email_rounded, size: 17, color: a)),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onUsername,
              child: Row(children: [
                Text(username.isEmpty ? T('set_username') : '@$username',
                    textDirection: username.isEmpty ? null : TextDirection.ltr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
                const SizedBox(width: 6),
                Icon(username.isEmpty ? Icons.add_circle_outline_rounded : Icons.edit_rounded, size: 13, color: t.hintColor),
              ]),
            ),
          ),
        ]),
        if (school.isNotEmpty || city.isNotEmpty) ...[
          const SizedBox(height: 8),
          Divider(height: 1, thickness: 0.6, color: hair),
          IntrinsicHeight(
            child: Row(children: [
              if (school.isNotEmpty) _cell(context, Icons.school_rounded, T('school_word'), school),
              if (school.isNotEmpty && city.isNotEmpty) VerticalDivider(width: 1, thickness: 0.6, color: hair),
              if (city.isNotEmpty) _cell(context, Icons.place_rounded, T('area_word'), city, onTap: onMap),
            ]),
          ),
          Divider(height: 1, thickness: 0.6, color: hair),
        ],
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
            child: Text(bio, textAlign: bioIsLatin(bio) ? TextAlign.left : TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis,
                textDirection: bioIsLatin(bio) ? TextDirection.ltr : null,
                style: TextStyle(fontSize: 13, height: 1.5, color: t.hintColor)),
          ),
      ]),
    );
  }
}
