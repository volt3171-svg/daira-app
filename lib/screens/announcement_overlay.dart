import 'dart:ui';

import 'package:flutter/material.dart';

import '../glass_theme.dart';
import '../strings.dart';
import '../widgets.dart';
import 'profile_home.dart' show kProfGold;

/// إعلان لوحة الإدارة: بيتفتح في نص الشاشة أول ما التطبيق يفتح،
/// بحركة ظهور ناعمة (شفافية + تكبير)، وبيتقفل من الـX أو من برّه الكارت.
Future<void> showAnnouncementOverlay(BuildContext context, {required String title, required String body}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: T('close'),
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (c, _, __) => AnnouncementOverlay(title: title, body: body, onClose: () => Navigator.of(c).pop()),
    transitionBuilder: (c, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween<double>(begin: 0.86, end: 1).animate(curved), child: child),
      );
    },
  );
}

/// كارت الإعلان نفسه. مفصول لوحده عشان يتصوّر ويتختبر من غير ما نفتح الشاشة كلها.
class AnnouncementOverlay extends StatelessWidget {
  final String title;
  final String body;
  final VoidCallback onClose;
  const AnnouncementOverlay({super.key, required this.title, required this.body, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                decoration: BoxDecoration(
                  color: t.brightness == Brightness.dark
                      ? const Color(0xFF11151F).withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: accentOn(context).withValues(alpha: 0.22), width: 1),
                ),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(color: accentOn(context).withValues(alpha: .14), shape: BoxShape.circle),
                      child: Icon(Icons.campaign_rounded, size: 17, color: accentOn(context)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(T('ann_visible_now'),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentOn(context))),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, height: 1.3)),
                  if (body.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: SingleChildScrollView(
                        child: Text(body, style: TextStyle(fontSize: 13.5, height: 1.55, color: t.hintColor)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kProfGold,
                        foregroundColor: const Color(0xFF14171F),
                        minimumSize: const Size(96, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: onClose,
                      child: Text(
                        T('ok'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
