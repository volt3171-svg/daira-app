import 'package:flutter/material.dart';
import 'strings.dart';
import 'widgets.dart';

/// كارت «فاضل خطوتين»: بيظهر بعد الرجوع من جوجل لما الكود أو الاسم يكون ناقص.
/// الاسم هنا هو اللي بيكتبه هو، مش اسم حساب جوجل.
class GoogleFinishCard extends StatelessWidget {
  const GoogleFinishCard({
    super.key,
    required this.invite,
    required this.name,
    required this.busy,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController invite;
  final TextEditingController name;
  final bool busy;
  final String? error;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    InputDecoration dec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13.5, color: t.hintColor.withValues(alpha: .75), fontWeight: FontWeight.w400),
      filled: true, fillColor: t.brightness == Brightness.dark ? Colors.white.withValues(alpha: .04) : Colors.black.withValues(alpha: .04),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: kSlate.withValues(alpha: .6), width: 1.4)),
    );
    Widget label(String v) => Padding(padding: const EdgeInsets.only(bottom: 7, right: 4, left: 4),
        child: Align(alignment: AlignmentDirectional.centerStart,
            child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.hintColor))));

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(T('google_finish_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(T('google_finish_hint'), style: TextStyle(fontSize: 12.5, color: t.hintColor, height: 1.55)),
        const SizedBox(height: 14),
        label(T('invite')),
        TextField(controller: invite, textCapitalization: TextCapitalization.characters, textDirection: TextDirection.ltr, decoration: dec(T('enter_invite_code'))),
        const SizedBox(height: 12),
        label(T('your_name')),
        TextField(controller: name, decoration: dec(T('your_name_hint'))),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(error!, textAlign: TextAlign.center,
            style: TextStyle(color: t.colorScheme.error, fontSize: 12.5, height: 1.5))),
        const SizedBox(height: 14),
        SizedBox(height: 50, child: FilledButton(
          onPressed: busy ? null : onSubmit,
          child: busy ? const BlockWait(size: 22, color: Color(0xFF06201B))
              : Text(T('google_finish_btn'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
        )),
      ]),
    );
  }
}
