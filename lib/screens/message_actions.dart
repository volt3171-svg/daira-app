import 'package:flutter/material.dart';
import 'package:app/widgets.dart';

/// اختيارات الرسالة لما تضغط عليها ضغطة طويلة.
/// «حذف عند الكل» بتظهر لصاحب الرسالة بس.
class MessageActionsSheet extends StatelessWidget {
  const MessageActionsSheet({
    super.key,
    required this.mine,
    required this.onPick,
    this.hasText = true,
    this.hasImage = true,
  });
  final bool mine;
  final bool hasText;
  final bool hasImage;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
              child: Row(
                children: [
                  for (final e in kRxEmojis)
                    Expanded(
                      child: InkWell(
                        onTap: () => onPick('react:$e'),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Center(
                            child: Text(
                              e,
                              style: const TextStyle(fontSize: 19, height: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (hasText)
              DairaSheetRow(
                icon: Icons.copy_rounded,
                label: 'انسخ',
                onTap: () => onPick('copy'),
              ),
            DairaSheetRow(
              icon: Icons.reply_rounded,
              label: 'رد',
              onTap: () => onPick('reply'),
            ),
            DairaSheetRow(
              icon: Icons.shortcut_rounded,
              label: 'إعادة توجيه',
              onTap: () => onPick('forward'),
            ),
            if (hasImage)
              DairaSheetRow(
                icon: Icons.download_rounded,
                label: 'احفظ الصورة',
                onTap: () => onPick('save'),
              ),
            DairaSheetRow(
              icon: Icons.delete_outline_rounded,
              label: 'حذف عندي',
              onTap: () => onPick('hide'),
            ),
            if (mine)
              DairaSheetRow(
                icon: Icons.delete_forever_rounded,
                label: 'حذف عند الكل',
                danger: true,
                onTap: () => onPick('delete'),
              ),
          ],
        ),
      ),
    );
  }
}
