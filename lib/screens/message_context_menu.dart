import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:app/widgets.dart';

/// قايمة الرسالة على شكل iPhone: الرسالة المضغوطة بتطلع قدام، الباقي بيتغبّش
/// ويغمّق، وتحتها قايمة صغيرة مدورة. بترجّع قيمة الاختيار أو null.
Future<String?> showMessageContextMenu(
  BuildContext context, {
  required Rect anchor,
  required Widget bubble,
  required bool mine,
  required bool hasText,
  required bool hasImage,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 240),
    // من غير ده الصفحة كلها بتعمل fade افتراضي: نسخة الرسالة بتتخيّل فوق الأصلية (شبح) والغبش بيطلع فجأة.
    transitionBuilder: (c, a, b, child) => child,
    pageBuilder: (c, a, b) => _MenuPage(anchor: anchor, bubble: bubble, mine: mine, hasText: hasText, hasImage: hasImage),
  );
}

class _Item {
  final IconData icon;
  final String label, value;
  final bool danger;
  const _Item(this.icon, this.label, this.value, {this.danger = false});
}

class _MenuPage extends StatelessWidget {
  const _MenuPage({required this.anchor, required this.bubble, required this.mine, required this.hasText, required this.hasImage});
  final Rect anchor;
  final Widget bubble;
  final bool mine, hasText, hasImage;

  @override
  Widget build(BuildContext context) {
    final a = ModalRoute.of(context)!.animation!;
    final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final soft = CurvedAnimation(parent: a, curve: Curves.easeInOut);
    final size = MediaQuery.of(context).size;
    final pad = MediaQuery.of(context).padding;
    final items = <_Item>[
      if (hasText) const _Item(Icons.copy_rounded, 'انسخ', 'copy'),
      if (hasText) const _Item(Icons.ios_share_rounded, 'ابعتها لحد تاني', 'share'),
      if (hasImage) const _Item(Icons.download_rounded, 'احفظ الصورة', 'save'),
      const _Item(Icons.delete_outline_rounded, 'حذف عندي', 'hide'),
      if (mine) const _Item(Icons.delete_forever_rounded, 'حذف عند الكل', 'delete', danger: true),
    ];
    const menuW = 248.0, rowH = 50.0, gap = 10.0;
    final menuH = items.length * rowH;
    var top = anchor.bottom + gap;
    final maxBottom = size.height - pad.bottom - 12;
    var bubbleTop = anchor.top;
    // لو القايمة مش جايبة تحت الرسالة، نطلّع الاتنين لفوق.
    if (top + menuH > maxBottom) {
      final shift = top + menuH - maxBottom;
      bubbleTop = (anchor.top - shift).clamp(pad.top + 8, anchor.top);
      top = bubbleTop + anchor.height + gap;
      if (top + menuH > maxBottom) top = maxBottom - menuH;
    }
    final left = (anchor.center.dx < size.width / 2)
        ? anchor.left.clamp(12.0, size.width - menuW - 12)
        : (anchor.right - menuW).clamp(12.0, size.width - menuW - 12);
    return Material(
      type: MaterialType.transparency,
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: AnimatedBuilder(
              animation: soft,
              builder: (_, __) => BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16 * soft.value, sigmaY: 16 * soft.value),
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.52 * soft.value)),
              ),
            ),
          ),
        ),
        Positioned(
          left: anchor.left, top: bubbleTop, width: anchor.width,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1, end: 1.035).animate(curved),
            child: AnimatedBuilder(
              animation: soft,
              builder: (_, child) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45 * soft.value), blurRadius: 28, offset: const Offset(0, 10))],
                ),
                child: child,
              ),
              child: IgnorePointer(child: bubble),
            ),
          ),
        ),
        Positioned(
          left: left, top: top, width: menuW,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
            alignment: anchor.center.dx < size.width / 2 ? Alignment.topLeft : Alignment.topRight,
            child: FadeTransition(
              opacity: CurvedAnimation(parent: a, curve: const Interval(0, 0.6)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    color: const Color(0xFF2A2F40).withValues(alpha: 0.92),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) Container(height: 0.6, color: Colors.white.withValues(alpha: 0.10)),
                        InkWell(
                          onTap: () => Navigator.pop(context, items[i].value),
                          child: SizedBox(
                            height: rowH,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(children: [
                                Expanded(child: Text(items[i].label, style: TextStyle(
                                    fontSize: 15.5, fontWeight: FontWeight.w600,
                                    color: items[i].danger ? kDanger : Colors.white.withValues(alpha: 0.95)))),
                                Icon(items[i].icon, size: 20, color: items[i].danger ? kDanger : Colors.white.withValues(alpha: 0.85)),
                              ]),
                            ),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
