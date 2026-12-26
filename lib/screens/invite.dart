import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../share_sheet.dart';
import '../api.dart';
import '../widgets.dart';
import '../moments.dart';

/// Every member has a personal invite code with a small number of uses.
class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  Map<String, dynamic>? inv;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myInvite();
      if (mounted) setState(() { inv = r; loading = false; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) toast(context, context.read<AppState>().t('copied'), kind: ToastKind.done);
  }

  Future<void> _share(String code) async {
    final s = context.read<AppState>();
    try {
      await SharePlus.instance.share(ShareParams(text: '${s.t('invite_share_msg')}$code', subject: s.t('invite_title')));
    } catch (_) {
      if (mounted) await _copy(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final i = inv;
    final code = '${i?['code'] ?? ''}';
    final joined = ((i?['joined'] as List?) ?? const []).cast<Map>();
    final left = (i?['left'] as num?)?.toInt() ?? 0;
    final max = (i?['max_uses'] as num?)?.toInt() ?? 5;
    final qrSize = (MediaQuery.of(context).size.width * 0.55).clamp(140.0, 240.0);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('invite_title'))),
      body: loading
          ? const Center(child: DairaLoader())
          : RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
              Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
                Text(s.t('invite_your_code'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
                const SizedBox(height: 8),
                SelectableText(code, textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 6),
                Text('${s.t('invite_left')} $left ${s.t('invite_of')} $max',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: left > 0 ? kSlate : kPink)),
                if (i?['active'] == false) Padding(padding: const EdgeInsets.only(top: 6),
                  child: Text(s.t('invite_off'), textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: kPink, fontWeight: FontWeight.w700))),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _InviteCopyButton(code: code, onCopy: _copy)),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: code.isEmpty ? null : () => _share(code),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.ios_share_rounded, size: 18), const SizedBox(width: 6), Flexible(child: Text(s.t('invite_share'), maxLines: 1, overflow: TextOverflow.ellipsis))]))),
                ]),
              ]))),
              const SizedBox(height: 12),
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
                if (code.isNotEmpty)
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: QrImageView(data: '$kShareBase?c=$code', version: QrVersions.auto, size: qrSize, backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black))),
                const SizedBox(height: 10),
                Text(s.t('invite_rule'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, height: 1.45, color: Theme.of(context).hintColor)),
              ]))),
              const SizedBox(height: 12),
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('invite_joined'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (joined.isEmpty)
                  Text(s.t('invite_none_joined'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor))
                else
                  for (final j in joined) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
                    Icon(Icons.person_add_alt_1_rounded, size: 18, color: accentOn(context)),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${j['name'] ?? ''}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ])),
              ]))),
            ])),
    );
  }
}


/// زرار نسخ كود الدعوة: الأيقونة بتبدأ كليب وبتتحول لعلامة صح، والنص لـ«تم النسخ» ١٦٠٠ مللي.
class _InviteCopyButton extends StatefulWidget {
  final String code;
  final Future<void> Function(String) onCopy;
  const _InviteCopyButton({required this.code, required this.onCopy});
  @override
  State<_InviteCopyButton> createState() => _InviteCopyButtonState();
}

class _InviteCopyButtonState extends State<_InviteCopyButton> {
  bool _done = false;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    // زرار المرجع: pill ٤٦، radius ٢٣، حد ١، خلفية مرفوعة وظل، وضغط scale .95.
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final raised = t.cardTheme.color ??
        (dark ? const Color(0xFF232326) : Colors.white);
    final fg = t.colorScheme.onSurface;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.code.isEmpty
            ? null
            : () async {
                await widget.onCopy(widget.code);
                if (!mounted) return;
                setState(() => _done = true);
                _t?.cancel();
                _t = Timer(const Duration(milliseconds: 1600), () {
                  if (mounted) setState(() => _done = false);
                });
              },
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: raised,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: _done
                  ? kMoment.withValues(alpha: .4)
                  : t.dividerColor,
            ),
            boxShadow: dark
                ? const [
                    BoxShadow(color: Color(0x80000000), blurRadius: 2, offset: Offset(0, 1)),
                    BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 8)),
                  ]
                : const [
                    BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1)),
                    BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 6)),
                  ],
          ),
          child: Center(
            child: CopyMorph(
              done: _done,
              label: s.t('invite_copy'),
              doneLabel: s.t('copied'),
              iconSize: 18,
              color: fg,
              doneColor: kMoment,
              style: TextStyle(fontSize: 14, height: 1.2, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
