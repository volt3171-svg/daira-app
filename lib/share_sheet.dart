import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'api.dart';
import 'strings.dart';
import 'widgets.dart';
import 'glass_theme.dart';

/// صفحة المشاركة العامة: بتفتح من غير حساب وبتعرض الجروب أو الفعالية أو الحساب،
/// والكود بيتحط لوحده وقت التسجيل.
const String kShareBase = 'https://dayra-link.surge.sh/';

String shareLink({required String kind, required Object id, String code = ''}) {
  final c = code.trim();
  return '$kShareBase?t=$kind&id=$id${c.isEmpty ? '' : '&c=$c'}';
}

/// خلفية شيت المشاركة: غامقة معتمة، فمفيش حاجة من اللي ورا بتبان من جواه.
const Color kShareSheetBase = Color(0xFF151A24);
const Color kShareRowBg = Color(0xFF1E2531);

/// شيت مشاركة قياسي لكل التطبيق: مقبض سحب، عنوان، زرار مشاركة بيفتح شيت
/// الأندرويد نفسه (بأيقونات التطبيقات الحقيقية)، وبعده صفوف: نسخ، شير في شات،
/// إلغاء. مفيش X، وكل صف في سطره.
Future<void> showAppShareSheet(
  BuildContext context, {
  required String title,
  required String link,
  required String message,
  Future<void> Function()? onShareToChat,
  Widget? extra,
}) async {
  final s = context.read<AppState>();
  await showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    opaque: true,
    backgroundColor: kShareSheetBase,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _AppShareSheet(
      title: title,
      link: link,
      message: message,
      onShareToChat: onShareToChat,
      extra: extra,
      t: s,
    ),
  );
}

class _AppShareSheet extends StatelessWidget {
  const _AppShareSheet({
    required this.title,
    required this.link,
    required this.message,
    required this.t,
    this.onShareToChat,
    this.extra,
  });

  final String title;
  final String link;
  final String message;
  final AppState t;
  final Future<void> Function()? onShareToChat;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // مقبض السحب
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .28),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: kCream,
              ),
            ),
          ),
          // المشاركة بره التطبيق: شيت الأندرويد نفسه.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: kInk,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                ),
                onPressed: () async {
                  try {
                    await SharePlus.instance.share(ShareParams(text: message));
                  } catch (_) {}
                },
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(
                  t.t('share_outside'),
                  style: const TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          if (extra != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: extra!,
            ),
          ],
          _row(
            context,
            icon: Icons.copy_rounded,
            label: t.t('copy_link'),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: link));
              if (context.mounted) {
                Navigator.pop(context);
                toast(context, t.t('share_copied'), kind: ToastKind.done);
              }
            },
          ),
          if (onShareToChat != null)
            _row(
              context,
              icon: Icons.chat_bubble_outline_rounded,
              label: t.t('share_to_chat'),
              onTap: () async {
                Navigator.pop(context);
                await onShareToChat!();
              },
            ),
          _row(
            context,
            icon: Icons.close_rounded,
            label: t.t('cancel'),
            onTap: () => Navigator.pop(context),
            dim: true,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool dim = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: kShareRowBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon,
                    size: 19,
                    color: dim ? kCream.withValues(alpha: .65) : kCream),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: dim
                          ? kCream.withValues(alpha: .65)
                          : kCream,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شيت مشاركة جروب/فعالية/مكان/حساب: QR + اللينك + شيت المشاركة القياسي.
Future<void> showShareSheet(
  BuildContext context, {
  required String kind,
  required Object id,
  required String name,
}) async {
  final s = context.read<AppState>();
  var code = '';
  try {
    final inv = await s.api.myInvite();
    code = '${inv['code'] ?? ''}';
  } catch (_) {}
  if (!context.mounted) return;
  final link = shareLink(kind: kind, id: id, code: code);
  final msg = [
    TP('share_name_line', {'name': name}),
    link,
    TP('share_download', {'url': kShareBase}),
  ].join('\n');
  await showAppShareSheet(
    context,
    title: TP('share_title', {'name': name}),
    link: link,
    message: msg,
    extra: Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: glassCardDecoration(context, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // الكود محتاج خلفية بيضا عشان يتقرأ، فبنحطه في مربع أبيض جوه الكارت الزجاجي.
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: link,
              version: QrVersions.auto,
              size: 124,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.t('share_qr_hint'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: kAppFont,
              fontFamilyFallback: kAppFallback,
              fontSize: 12.5,
              height: 1.6,
              color: kInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
