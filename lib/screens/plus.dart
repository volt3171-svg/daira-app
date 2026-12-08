import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';

/// Plus: what you get, the price, how to pay (Vodafone Cash / InstaPay),
/// and the request you send with a transfer reference and a photo.
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});
  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  Map<String, dynamic>? d;
  bool loading = true;
  bool sending = false;
  String kind = 'monthly';
  String method = 'vodafone';
  String? proofPath;
  final refC = TextEditingController();

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { refC.dispose(); super.dispose(); }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myPlus();
      if (mounted) setState(() { d = r; loading = false; });
    } catch (e) {
      if (mounted) { setState(() => loading = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  String _planName(AppState s, String k) {
    if (k == 'quarterly') return s.t('plus_quarterly');
    if (k == 'monthly') return s.t('plus_monthly');
    return s.t('plus_free');
  }

  Future<void> _pick() async {
    final s = context.read<AppState>();
    final f = await s.api.pickImage();
    if (f == null) return;
    setState(() => sending = true);
    try {
      final p = await s.api.uploadProof(f);
      if (mounted) setState(() => proofPath = p);
    } catch (e) {
      if (mounted) toast(context, s.t('plus_upload_fail'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _submit() async {
    final s = context.read<AppState>();
    if (refC.text.trim().length < 4) { toast(context, s.t('plus_need_ref'), kind: ToastKind.error); return; }
    setState(() => sending = true);
    try {
      await s.api.plusSubmit(kind, method, refC.text.trim(), proofPath);
      refC.clear();
      proofPath = null;
      await load();
      if (mounted) toast(context, s.t('plus_sent'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _copy(String v) async {
    await Clipboard.setData(ClipboardData(text: v));
    if (mounted) toast(context, context.read<AppState>().t('copied'), kind: ToastKind.done);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final x = d;
    final plan = '${x?['plan'] ?? 'free'}';
    final isFree = plan == 'free';
    final daysLeft = (x?['days_left'] as num?)?.toInt() ?? 0;
    final priceM = '${x?['price_monthly'] ?? ''}';
    final priceQ = '${x?['price_quarterly'] ?? ''}';
    final voda = '${x?['vodafone'] ?? ''}';
    final insta = '${x?['instapay'] ?? ''}';
    final last = x?['last_request'] as Map?;
    final pending = last != null && '${last['status']}' == 'pending';
    final payTarget = method == 'vodafone' ? voda : insta;
    final dailyL = (x?['daily_limit'] as num?)?.toInt() ?? 0;
    final dailyU = (x?['daily_used'] as num?)?.toInt() ?? 0;
    final perL = (x?['period_limit'] as num?)?.toInt() ?? 0;
    final perU = (x?['period_used'] as num?)?.toInt() ?? 0;
    final perD = (x?['period_days'] as num?)?.toInt() ?? 30;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('plus_title'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
              // current plan
              Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(isFree ? Icons.person_rounded : Icons.stars_rounded, color: isFree ? Theme.of(context).hintColor : kMint, size: 26),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('plus_current'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                    Text(_planName(s, plan), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  ])),
                  if (!isFree) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: kMint.withValues(alpha: .15), borderRadius: BorderRadius.circular(20)),
                    child: Text('${s.t('plus_days_left')} $daysLeft ${s.t('plus_day')}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kMint))),
                ]),
                if (!isFree) Padding(padding: const EdgeInsets.only(top: 6),
                  child: Text('${s.t('plus_until')} ${_date('${x?['plan_until'] ?? ''}')}',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor))),
                if (!isFree && daysLeft <= 7) Padding(padding: const EdgeInsets.only(top: 8),
                  child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kPink.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
                    child: Text(s.t('plus_renew_nudge'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPink)))),
                const SizedBox(height: 12),
                _bar(s, s.t('plus_today'), dailyU, dailyL),
                const SizedBox(height: 8),
                _bar(s, '${s.t('plus_period')} $perD ${s.t('plus_day')}', perU, perL),
              ]))),
              const SizedBox(height: 12),
              // what you get
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('plus_compare'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(s.t('plus_more_ai'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                const SizedBox(height: 10),
                _row(s, s.t('plus_row_day'), '50', '200'),
                _row(s, s.t('plus_row_30'), '500', '3000'),
                _row(s, s.t('plus_row_90'), '—', '10000'),
                const SizedBox(height: 8),
                Text(s.t('plus_same'), style: TextStyle(fontSize: 11.5, height: 1.45, color: Theme.of(context).hintColor)),
                const SizedBox(height: 4),
                Text(s.t('plus_rest_same'), style: TextStyle(fontSize: 11.5, height: 1.45, color: Theme.of(context).hintColor)),
              ]))),
              const SizedBox(height: 12),
              // prices
              Row(children: [
                Expanded(child: _planCard(s, 'monthly', s.t('plus_monthly'), priceM, '30 ${s.t('plus_day')}', kind == 'monthly', () => setState(() => kind = 'monthly'))),
                const SizedBox(width: 10),
                Expanded(child: _planCard(s, 'quarterly', s.t('plus_quarterly'), priceQ, '90 ${s.t('plus_day')}', kind == 'quarterly', () => setState(() => kind = 'quarterly'))),
              ]),
              const SizedBox(height: 12),
              if (pending)
                Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                  const Icon(Icons.hourglass_top_rounded, size: 34, color: kAmber),
                  const SizedBox(height: 8),
                  Text(s.t('plus_pending'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(s.t('plus_pending_sub'), textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.45, color: Theme.of(context).hintColor)),
                ])))
              else
                Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t('plus_pay_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(s.t('plus_pay_how'), style: TextStyle(fontSize: 12, height: 1.5, color: Theme.of(context).hintColor)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _methodChip(s, 'vodafone', s.t('plus_vodafone'), Icons.phone_android_rounded)),
                    const SizedBox(width: 10),
                    Expanded(child: _methodChip(s, 'instapay', s.t('plus_instapay'), Icons.account_balance_rounded)),
                  ]),
                  const SizedBox(height: 10),
                  Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: payTarget.isEmpty ? kPink.withValues(alpha: .4) : kMint.withValues(alpha: .4))),
                    child: Row(children: [
                      Icon(payTarget.isEmpty ? Icons.info_outline_rounded : Icons.copy_rounded, size: 18, color: payTarget.isEmpty ? kPink : kMint),
                      const SizedBox(width: 8),
                      Expanded(child: Text(payTarget.isEmpty ? s.t('plus_not_set') : payTarget,
                        textDirection: payTarget.isEmpty ? null : TextDirection.ltr,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: payTarget.isEmpty ? kPink : null))),
                      if (payTarget.isNotEmpty) TextButton(onPressed: () => _copy(payTarget), child: Text(s.t('copied_copy'))),
                    ])),
                  const SizedBox(height: 12),
                  TextField(controller: refC, decoration: InputDecoration(labelText: s.t('plus_ref'), border: const OutlineInputBorder()),
                    textInputAction: TextInputAction.done),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: sending ? null : _pick,
                    icon: Icon(proofPath == null ? Icons.image_outlined : Icons.check_circle_rounded, size: 18, color: proofPath == null ? null : kMint),
                    label: Text(proofPath == null ? s.t('plus_proof_add') : s.t('plus_proof_ok'))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: (sending || payTarget.isEmpty) ? null : _submit,
                    child: Text(sending ? s.t('plus_sending') : '${s.t('plus_send')} · ${kind == 'monthly' ? priceM : priceQ} ${s.t('plus_egp')}'))),
                ]))),
              if (last != null && !pending) Padding(padding: const EdgeInsets.only(top: 12),
                child: Card(child: ListTile(
                  leading: Icon('${last['status']}' == 'approved' ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: '${last['status']}' == 'approved' ? kMint : kPink),
                  title: Text('${last['status']}' == 'approved' ? s.t('plus_approved') : s.t('plus_rejected'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  subtitle: Text('${last['note'] ?? ''}', style: const TextStyle(fontSize: 12)),
                ))),
              const SizedBox(height: 20),
            ])),
    );
  }

  String _date(String iso) {
    if (iso.length < 10) return '—';
    return iso.substring(0, 10);
  }

  Widget _bar(AppState s, String label, int used, int limit) {
    final f = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    final pct = limit <= 0 ? 0 : ((used / limit) * 100).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
        Text('$used / $limit · $pct%', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 4),
      ClipRRect(borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: f, minHeight: 7,
          backgroundColor: Theme.of(context).dividerColor.withValues(alpha: .3),
          valueColor: AlwaysStoppedAnimation(f >= .9 ? kPink : kMint))),
    ]);
  }

  Widget _row(AppState s, String label, String free, String plus) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(flex: 4, child: Text(label, style: const TextStyle(fontSize: 12))),
      Expanded(flex: 2, child: Text(free, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Theme.of(context).hintColor))),
      Expanded(flex: 2, child: Text(plus, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: kMint))),
    ]));

  Widget _planCard(AppState s, String k, String title, String price, String dur, bool sel, VoidCallback onTap) {
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? kMint.withValues(alpha: .1) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? kMint : Theme.of(context).dividerColor.withValues(alpha: .4), width: sel ? 1.6 : 1)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(price.isEmpty ? '—' : price, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(width: 4),
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(s.t('plus_egp'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor))),
          ]),
          Text(dur, style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
        ])));
  }

  Widget _methodChip(AppState s, String k, String label, IconData icon) {
    final sel = method == k;
    return InkWell(onTap: () => setState(() => method = k), borderRadius: BorderRadius.circular(12),
      child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: sel ? kPrimary.withValues(alpha: .08) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sel ? kPrimary : Theme.of(context).dividerColor.withValues(alpha: .4))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: sel ? kPrimary : Theme.of(context).hintColor),
          const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, fontWeight: sel ? FontWeight.w900 : FontWeight.w600))),
        ])));
  }
}
