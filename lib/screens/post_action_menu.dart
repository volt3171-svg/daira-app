import 'package:flutter/material.dart';

import '../strings.dart';
import '../widgets.dart' show kAppFont, kAppFallback;

/// قائمة إجراءات البوست (⋯): كارت مدوّر بلون السيرفس، بظل خفيف ومن غير بوردر،
/// بيتفتح ملزوق في زرار ⋯ ومحاذي لحرفه، وبيتقفل بالضغط برة.
/// لو مفيش مكان تحت الزرار بيفتح فوقه. بيرجع 'edit' أو 'delete' أو null.
Future<String?> showPostActionMenu(
  BuildContext context, {
  required Rect anchor,
}) {
  const w = 176.0;
  const h = 104.0;
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'post-menu',
    // مفيش تعتيم: القائمة صغيرة ومش غطّاية على الشاشة.
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (c, _, __) {
      final size = MediaQuery.sizeOf(c);
      var left = anchor.left;
      // محاذاة لحرف الزرار، ولو هتخرج من الشاشة بترجع لجوه.
      if (left + w > size.width - 10) left = size.width - 10 - w;
      if (left < 10) left = 10;
      var top = anchor.bottom + 6;
      if (top + h > size.height - 28) top = anchor.top - 6 - h;
      if (top < 10) top = 10;
      return Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: w,
            child: const _PostMenuCard(),
          ),
        ],
      );
    },
    transitionBuilder: (c, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: .95, end: 1).animate(curved),
          alignment: Alignment.topLeft,
          child: child,
        ),
      );
    },
  );
}

class _PostMenuCard extends StatelessWidget {
  const _PostMenuCard();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    // لون سيرفس مرتفع شوية عن الخلفية: في الغامق رمادي مزرق، وفي الفاتح
    // أبيض كريمي — عشان الكارت يبان من غير بوردر.
    final surface = dark
        ? const Color(0xFF23272F)
        : const Color(0xFFFCF9F2);
    final danger = const Color(0xFFE0574C);
    final ink = t.colorScheme.onSurface;

    Widget row(IconData icon, String label, Color color, String value) => InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => Navigator.pop(context, value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: surface,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: dark ? .38 : .16),
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(Icons.edit_outlined, T('edit_word'), ink, 'edit'),
            // فاصل رفيع بين التعديل والمسح.
            Divider(
              height: 1,
              thickness: 1,
              indent: 13,
              endIndent: 13,
              color: t.dividerColor.withValues(alpha: dark ? .45 : .7),
            ),
            row(Icons.delete_outline_rounded, T('delete_word'), danger, 'delete'),
          ],
        ),
      ),
    );
  }
}
