import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:app/widgets.dart';

/// قايمة الرسالة على شكل iPhone: الرسالة المضغوطة بتطلع قدام، الباقي بيتغبّش
/// ويغمّق، وتحتها قايمة صغيرة مدورة. بترجّع قيمة الاختيار أو null.
/// بند في القايمة (لما القايمة تتستخدم لحاجة غير الرسايل، زي قايمة الشاتات).
class ContextMenuItem {
  final IconData icon;
  final String label, value;
  final bool danger;
  const ContextMenuItem(this.icon, this.label, this.value, {this.danger = false});
}

Future<String?> showMessageContextMenu(
  BuildContext context, {
  required Rect anchor,
  required Widget bubble,
  bool mine = false,
  bool hasText = false,
  bool hasImage = false,
  List<ContextMenuItem>? custom,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 240),
    // من غير ده الصفحة كلها بتعمل fade افتراضي: نسخة الرسالة بتتخيّل فوق الأصلية (شبح) والغبش بيطلع فجأة.
    transitionBuilder: (c, a, b, child) => child,
    pageBuilder: (c, a, b) => _MenuPage(anchor: anchor, bubble: bubble, mine: mine, hasText: hasText, hasImage: hasImage, custom: custom),
  );
}

class _Item {
  final IconData icon;
  final String label, value;
  final bool danger;
  const _Item(this.icon, this.label, this.value, {this.danger = false});
}

class _MenuPage extends StatelessWidget {
  const _MenuPage({required this.anchor, required this.bubble, required this.mine, required this.hasText, required this.hasImage, this.custom});
  final List<ContextMenuItem>? custom;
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
    final items = custom != null
        ? [for (final c in custom!) _Item(c.icon, c.label, c.value, danger: c.danger)]
        : <_Item>[
      if (hasText) const _Item(Icons.copy_rounded, 'انسخ', 'copy'),
      const _Item(Icons.reply_rounded, 'رد', 'reply'),
      const _Item(Icons.shortcut_rounded, 'إعادة توجيه', 'forward'),
      if (hasImage) const _Item(Icons.download_rounded, 'احفظ الصورة', 'save'),
      const _Item(Icons.delete_outline_rounded, 'حذف عندي', 'hide'),
      if (mine) const _Item(Icons.delete_forever_rounded, 'حذف عند الكل', 'delete', danger: true),
    ];
    const menuW = 182.0, rowH = 42.0, gap = 14.0, edge = 10.0;
    // شريط إيموجي صغير عايم فوق الرسالة نفسها، للرسايل بس (مش لقوايم الشاتات).
    final rx = custom == null ? kRxEmojis : null;
    final menuH = items.length * rowH;
    final spaceL = anchor.left - edge - gap;
    final spaceR = size.width - anchor.right - edge - gap;
    final side = spaceR >= spaceL ? 1 : -1; // 1: يمين الرسالة، -1: شمالها
    final fitsSide = (side == 1 ? spaceR : spaceL) >= menuW;
    var bubbleTop = anchor.top;
    double left, top;
    Alignment origin;
    double capTop = 0, capW = 264;
    if (fitsSide) {
      // جنب الرسالة، على نص ارتفاعها، جوه الشاشة.
      left = side == 1 ? anchor.right + gap : anchor.left - gap - menuW;
      top = (anchor.center.dy - menuH / 2).clamp(pad.top + edge, size.height - pad.bottom - edge - menuH);
      origin = side == 1 ? Alignment.centerLeft : Alignment.centerRight;
    } else {
      // رسالة عريضة مفيش جنبها مكان: القايمة تحتها (أو فوقها لو مفيش تحت).
      top = anchor.bottom + gap;
      final maxBottom = size.height - pad.bottom - edge;
      if (top + menuH > maxBottom) {
        final shift = top + menuH - maxBottom;
        bubbleTop = (anchor.top - shift).clamp(pad.top + 8, anchor.top);
        top = bubbleTop + anchor.height + gap;
        if (top + menuH > maxBottom) top = maxBottom - menuH;
      }
      left = (anchor.center.dx < size.width / 2)
          ? anchor.left.clamp(edge, size.width - menuW - edge)
          : (anchor.right - menuW).clamp(edge, size.width - menuW - edge);
      origin = anchor.center.dx < size.width / 2 ? Alignment.topLeft : Alignment.topRight;
    }
    // الكبسولة والقايمة مايتلاقوش أبدًا: الكبسولة فوق الرسالة والقايمة تحتها،
    // ولو مفيش مكان فوق الرسالة، الاتنين ينزلوا تحت بعض.
    if (rx != null) {
      const capH = 46.0, capGap = 10.0, screenPad = 6.0;
      final belowBubble = bubbleTop + anchor.height + capGap;
      final aboveBubble = bubbleTop - capH - capGap;
      final maxBottom = size.height - pad.bottom - screenPad;
      if (aboveBubble >= pad.top + screenPad) {
        capTop = aboveBubble;
        top = belowBubble;
        if (top + menuH > maxBottom) {
          final alt = capTop - capGap - menuH;
          top = alt >= pad.top + screenPad ? alt : (maxBottom - menuH);
        }
      } else {
        capTop = belowBubble;
        top = capTop + capH + capGap;
        if (top + menuH > maxBottom) {
          final alt = capTop - capGap - menuH;
          top = alt >= pad.top + screenPad ? alt : (maxBottom - menuH);
        }
      }
      capW = size.width - 2 * edge < 264.0 ? size.width - 2 * edge : 264.0;
      left = (anchor.center.dx - menuW / 2).clamp(edge, size.width - menuW - edge);
      origin = Alignment.center;
    }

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
                  boxShadow: custom != null ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.45 * soft.value), blurRadius: 28, offset: const Offset(0, 10))],
                ),
                child: child,
              ),
              child: IgnorePointer(child: bubble),
            ),
          ),
        ),
        if (rx != null)
          Positioned(
            top: capTop,
            left: (anchor.center.dx - capW / 2).clamp(edge, size.width - capW - edge),
            width: capW,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
              alignment: Alignment.bottomCenter,
              child: FadeTransition(
                opacity: CurvedAnimation(parent: a, curve: const Interval(0, 0.5)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(23),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      height: 46,
                      color: const Color(0xFF2A2F40).withValues(alpha: 0.94),
                      child: Row(children: [
                        for (final e in rx) Expanded(
                          child: InkWell(
                            onTap: () => Navigator.pop(context, 'react:$e'),
                            child: Center(child: Text(e, style: const TextStyle(fontSize: 19, height: 1))),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: left, top: top, width: menuW,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
            alignment: origin,
            child: FadeTransition(
              opacity: CurvedAnimation(parent: a, curve: const Interval(0, 0.6)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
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
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(children: [
                                Expanded(child: Text(items[i].label, style: TextStyle(
                                    fontSize: 13.5, fontWeight: FontWeight.w600,
                                    color: items[i].danger ? kDanger : Colors.white.withValues(alpha: 0.95)))),
                                Icon(items[i].icon, size: 17, color: items[i].danger ? kDanger : Colors.white.withValues(alpha: 0.85)),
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
