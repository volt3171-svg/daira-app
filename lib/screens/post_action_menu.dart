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
  // عرض على قد المحتوى، مش نسبة من الشاشة.
  const w = 110.0;
  const h = 74.0;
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
    // لون سيرفس أقرب للخلفية شوية: الكارت يبان بالفرق في اللون بس، من غير
    // أي بوردر أو ستروك أو أوترلاين.
    // نفس لون كروت التطبيق: أبيض في الفاتح، رمادي مزرق في الغامق.
    final surface = dark ? const Color(0xFF20242B) : Colors.white;
    final danger = const Color(0xFFE0574C);
    final ink = t.colorScheme.onSurface;

    Widget row(IconData icon, String label, Color color, String value) =>
        InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => Navigator.pop(context, value),
      child: SizedBox(
        height: 34,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      // ظل خفيف جدًا: مفيش elevation ومفيش shape، فمستحيل يطلع خط حوالين الكارت.
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .30 : .06),
            blurRadius: 18,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .16 : .04),
            blurRadius: 4,
            spreadRadius: 0,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: surface,
        elevation: 0,
        borderRadius: BorderRadius.circular(11),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row(Icons.edit_outlined, T('edit_word'), ink, 'edit'),
              // فاصل رفيع جدًا بين التعديل والمسح.
              Divider(
                height: .8,
                thickness: .8,
                indent: 8,
                endIndent: 8,
                color: t.dividerColor.withValues(alpha: dark ? .35 : .6),
              ),
              row(Icons.delete_outline_rounded, T('delete_word'), danger,
                  'delete'),
            ],
          ),
        ),
      ),
    );
  }
}
