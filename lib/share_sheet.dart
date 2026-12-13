import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'strings.dart';
import 'widgets.dart';

/// صفحة المشاركة العامة: بتفتح من غير حساب وبتعرض الجروب أو الفعالية أو المكان
/// أو الحساب، والكود بيتحط لوحده وقت التسجيل.
const String kShareBase = 'https://dayra-link.surge.sh/';

String shareLink({required String kind, required Object id, String code = ''}) {
  final c = code.trim();
  return '$kShareBase?t=$kind&id=$id${c.isEmpty ? '' : '&c=$c'}';
}

/// شيت المشاركة: كود QR + اللينك + واتساب + نسخ.
Future<void> showShareSheet(BuildContext context, {required String kind, required Object id, required String name}) async {
  final s = context.read<AppState>();
  var code = '';
  try { final inv = await s.api.myInvite(); code = '${inv['code'] ?? ''}'; } catch (_) {}
  if (!context.mounted) return;
  final link = shareLink(kind: kind, id: id, code: code);
  // الرسالة اللي بتتبعت: اسم المكان/الحساب، اللينك، وسطر إن التطبيق بيتنزّل من
  // موقع التحميل، عشان اللي بيستقبلها يقدر يثبّت على طول حتى لو مش عنده التطبيق.
  final msg = [
    TP('share_name_line', {'name': name}),
    link,
    TP('share_download', {'url': kShareBase}),
  ].join('\n');
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ShareSheet(link: link, msg: msg, name: name),
  );
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({required this.link, required this.msg, required this.name});
  final String link;
  final String msg;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final hint = Theme.of(context).hintColor;
    return Container(
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(22))),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: SafeArea(top: false, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 38, height: 4, decoration: BoxDecoration(color: hint.withOpacity(0.4), borderRadius: BorderRadius.circular(99))),
        const SizedBox(height: 12),
        Text(TP('share_title', {'name': name}), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800), maxLines: 2, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: QrImageView(data: link, version: QrVersions.auto, size: 158, backgroundColor: Colors.white)),
        const SizedBox(height: 6),
        Text(s.t('share_qr_hint'), style: TextStyle(fontSize: 11, color: hint)),
        const SizedBox(height: 10),
        Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: hint.withOpacity(0.10), borderRadius: BorderRadius.circular(12)),
          child: Text(link, style: const TextStyle(fontSize: 11.5), maxLines: 2, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr)),
        const SizedBox(height: 10),
        // معاينة الرسالة زي ما هتتبعت بالظبط
        Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: hint.withOpacity(0.06), borderRadius: BorderRadius.circular(12),
            border: Border.all(color: hint.withOpacity(0.18))),
          child: Text(msg, style: const TextStyle(fontSize: 11.5, height: 1.5), maxLines: 5, overflow: TextOverflow.ellipsis)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
            onPressed: () async {
              final u = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
              try { await launchUrl(u, mode: LaunchMode.externalApplication); } catch (_) {}
            },
            icon: const Icon(Icons.chat_rounded, size: 18), label: Text(s.t('share_wa')))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
            onPressed: () async {
              try { await SharePlus.instance.share(ShareParams(text: msg)); } catch (_) {}
            },
            icon: const Icon(Icons.ios_share_rounded, size: 18), label: Text(s.t('share_more')))),
        ]),
        const SizedBox(height: 4),
        TextButton.icon(onPressed: () async {
          await Clipboard.setData(ClipboardData(text: link));
          if (context.mounted) toast(context, s.t('share_copied'), kind: ToastKind.done);
        }, icon: const Icon(Icons.copy_rounded, size: 17), label: Text(s.t('share_copy'))),
        Text(s.t('share_guest_note'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.45, color: hint)),
      ]))),
    );
  }
}
