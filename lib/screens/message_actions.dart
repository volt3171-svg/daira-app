import 'package:flutter/material.dart';
import 'package:app/widgets.dart';

/// اختيارات الرسالة لما تضغط عليها ضغطة طويلة.
/// «حذف عند الكل» بتظهر لصاحب الرسالة بس.
class MessageActionsSheet extends StatelessWidget {
  const MessageActionsSheet({super.key, required this.mine, required this.onPick, this.hasText = true, this.hasImage = true});
  final bool mine;
  final bool hasText;
  final bool hasImage;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xFF1F2330) : Colors.white;
    Widget row(IconData ic, String label, String value, {Color? color}) => ListTile(
          leading: Icon(ic, size: 21, color: color ?? Theme.of(context).hintColor),
          title: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
          onTap: () => onPick(value),
        );
    return Material(
      color: card,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 4),
            width: 38, height: 4,
            decoration: BoxDecoration(color: Theme.of(context).hintColor.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(2)),
          ),
          if (!mine || true) Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
            child: Row(children: [
              for (final e in kRxEmojis) Expanded(
                child: InkWell(
                  onTap: () => onPick('react:$e'),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Center(child: Text(e, style: const TextStyle(fontSize: 19, height: 1)))),
                ),
              ),
            ]),
          ),
          if (hasText) row(Icons.copy_rounded, 'انسخ', 'copy'),
          row(Icons.reply_rounded, 'رد', 'reply'),
          row(Icons.shortcut_rounded, 'إعادة توجيه', 'forward'),
          if (hasImage) row(Icons.download_rounded, 'احفظ الصورة', 'save'),
          row(Icons.delete_outline_rounded, 'حذف عندي', 'hide'),
          if (mine) row(Icons.delete_forever_rounded, 'حذف عند الكل', 'delete', color: kPink),
          const SizedBox(height: 6),
        ]),
      ),
    );
  }
}
