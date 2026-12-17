import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import 'football.dart';

/// شاشة تأكيد الحجز: بتفتح بعد ما الحجز يتم، وبتعرض كل تفاصيله في مكان واحد.
class BookingConfirmedScreen extends StatefulWidget {
  final int bookingId;
  const BookingConfirmedScreen({super.key, required this.bookingId});
  @override
  State<BookingConfirmedScreen> createState() => _BookingConfirmedScreenState();
}

class _BookingConfirmedScreenState extends State<BookingConfirmedScreen> {
  Map<String, dynamic>? card;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final c = await s.api.bookingCard(widget.bookingId);
      if (mounted) setState(() => card = c);
    } catch (e) {
      if (!mounted) return;
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: kBgDark,
      body: SafeArea(
        child: card == null
            ? const Center(child: DairaLoader())
            : BookingDoneView(card: card!, lang: s.lang, onDone: () => Navigator.pop(context)),
      ),
    );
  }
}

/// الشكل نفسه، من غير أي نداء للسيرفر، عشان يترندر ويتختبر لوحده.
class BookingDoneView extends StatelessWidget {
  final Map<String, dynamic> card;
  final String lang;
  final VoidCallback? onDone;
  const BookingDoneView({super.key, required this.card, this.lang = 'ar', this.onDone});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    final c = card;
    final link = '${c['map'] ?? ''}'.trim();
    final phone = '${c['phone'] ?? ''}'.trim();
    final dep = (c['deposit'] as num?)?.toInt();
    final numTxt = '${c['pay_number'] ?? ''}'.trim();
    final meth = '${c['pay_method'] ?? ''}'.trim();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(
            width: 116, height: 116,
            decoration: BoxDecoration(color: accentOn(context).withValues(alpha: 0.16), shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 58, color: accentOn(context)),
          ),
        ),
        const SizedBox(height: 22),
        Text(T('booking_confirmed_title'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: inkOn(context), height: 1.15)),
        const SizedBox(height: 6),
        Text(T('booking_pending'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: accentOn(context))),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: glassCardDecoration(context, 22),
          child: Column(children: [
            _row(context, T('pitch_word'), '${c['pitch'] ?? ''}'),
            _row(context, T('date'), '${shortDate(c['play_date'])} · ${startText(c['starts_at'])} · ${TP('n_min', {'n': c['minutes']})}'),
            _row(context, T('players'), '${c['players'] ?? ''}'),
            _row(context, T('total'), TP('egp_n', {'n': c['total'] ?? 0})),
            _row(context, T('per_player_2'), TP('egp_n', {'n': c['per_player'] ?? 0})),
            _row(context, T('booking_no'), '#${c['id'] ?? ''}', last: true),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: glassCardDecoration(context, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(T('deposit_word'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(dep == null ? T('no_deposit') : TP('egp_n', {'n': dep}),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: dep == null ? muted : accentNow)),
            ]),
            if (numTxt.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [
              Text(numTxt, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              if (meth.isNotEmpty) Padding(padding: const EdgeInsets.only(right: 8),
                child: Text(meth, style: TextStyle(fontSize: 12, color: muted))),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () { Clipboard.setData(ClipboardData(text: numTxt)); toast(context, T('copied'), kind: ToastKind.done); },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(T('copy_number'), maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 12))),
            ]))
            else Padding(padding: const EdgeInsets.only(top: 6), child: Text(T('no_pay_number'),
              style: TextStyle(fontSize: 12, color: muted))),
            if (numTxt.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(T('deposit_line'),
              style: TextStyle(fontSize: 11.5, height: 1.6, color: muted))),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: glassCardDecoration(context, 18),
          child: Text(
            TP('cancel_by', {'d': '${shortDate(c['cancel_deadline'])} ${startText(c['cancel_deadline'])}'}),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: muted),
          ),
        ),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: cardColorOf(context),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () async {
                final ok = await _call(phone);
                if (!ok && context.mounted) toast(context, T('copied'), kind: ToastKind.done);
              },
              icon: Icon(Icons.phone_outlined, size: 18, color: accentOn(context)),
              label: Text(phone, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: inkOn(context))),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: cardColorOf(context),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: link.isNotEmpty ? link : '${c['pitch'] ?? ''}'));
              toast(context, T('copied'), kind: ToastKind.done);
            },
            child: Text(T('copy_place_link_short'),
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: inkOn(context))),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accentNow,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: onDone ?? () => Navigator.pop(context),
            child: Text(T('ok'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF07110D))),
          ),
        ),
      ]),
    );
  }

  /// بيفتح لوحة الاتصال برقم المكان، ولو مش قادر بيرجع false.
  Future<bool> _call(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    try {
      final ok = await launchUrl(Uri(scheme: 'tel', path: digits), mode: LaunchMode.externalApplication);
      if (ok) return true;
    } catch (_) {}
    try {
      await Clipboard.setData(ClipboardData(text: phone));
      return false;
    } catch (_) {
      return false;
    }
  }

  Widget _row(BuildContext context, String label, String value, {bool last = false}) {
    final muted = Theme.of(context).hintColor;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: last ? 14 : 13),
      child: Row(children: [
        Text(label, style: TextStyle(fontSize: 13.5, color: muted, fontWeight: FontWeight.w600)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: inkOn(context))),
        ),
      ]),
    );
  }
}
