import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../glass_theme.dart';
import '../widgets.dart';
import '../strings.dart';

const _gold = kPaidGold;
const _ink = kInk;

String _n(Object? v) => qty(v ?? '');

/// عدّاد دائري لتقدم الرصيد ناحية سعر منتج.
class _Gauge extends CustomPainter {
  const _Gauge(this.value, {this.stroke = 5});
  final double value;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke / 2 - 1;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .09)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Gauge old) =>
      old.value != value || old.stroke != stroke;
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key, this.debugData});

  /// بيانات جاهزة للرندر في الاختبارات بس، مش بتتستخدم في التطبيق.
  final Map<String, dynamic>? debugData;
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  Map<String, dynamic>? data;
  bool loading = true, failed = false, buying = false;
  Map<String, dynamic> trial = {};
  bool trialBusy = false;

  @override
  void initState() {
    super.initState();
    final d = widget.debugData;
    if (d != null) {
      data = d;
      trial = Map<String, dynamic>.from((d['trial'] as Map?) ?? const {});
      loading = false;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final r = await Future.wait([s.api.storeList(lang: s.lang), s.api.storeMyPoints()]);
      if (!mounted) return;
      setState(() {
        data = {
          ...Map<String, dynamic>.from(r[0]),
          'today': (r[1] as Map)['today'],
          'breakdown': (r[1] as Map)['breakdown'],
        };
        loading = false;
        failed = false;
      });
      try {
        final t = await s.api.plusTrialStatus();
        if (mounted) setState(() => trial = t);
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = data == null;
      });
      toast(context, context.read<AppState>().err(e), kind: ToastKind.error);
    }
  }

  int get _points => ((data?['points'] as num?) ?? 0).toInt();
  List<Map<String, dynamic>> get _products =>
      ((data?['products'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  Future<void> _buy(Map<String, dynamic> product) async {
    if (buying) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfirmSheet(product: product, points: _points),
    );
    if (ok != true || !mounted) return;
    setState(() => buying = true);
    final s = context.read<AppState>();
    try {
      final r = await s.api.storeBuy((product['id'] as num).toInt());
      if (!mounted) return;
      toast(context, TP('store_buy_done', {'n': _n(r['points'])}), kind: ToastKind.done);
      await _load();
      await s.loadEntitlements();
    } catch (e) {
      if (!mounted) return;
      final code = e is ApiError ? e.code : '';
      toast(
        context,
        code == 'not_enough_points' ? T('store_no_points') : s.err(e),
        kind: ToastKind.error,
      );
    } finally {
      if (mounted) setState(() => buying = false);
    }
  }

  Future<void> _startTrial() async {
    if (trialBusy) return;
    setState(() => trialBusy = true);
    final s = context.read<AppState>();
    try {
      await s.api.startPlusTrial();
      if (!mounted) return;
      toast(context, s.t('plus_trial_started'), kind: ToastKind.done);
      await _load();
      await s.loadEntitlements();
    } catch (e) {
      if (!mounted) return;
      toast(context, context.read<AppState>().err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => trialBusy = false);
    }
  }

  /// كارت التجربة المجانية: بيظهر مرة واحدة بس لحساب جديد، وبيقفل من نفسه بعد ما تتستخدم.
  Widget _trialCard() {
    final hint = Theme.of(context).hintColor;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_gold.withValues(alpha: .18), Colors.white.withValues(alpha: .04)],
        ),
        border: Border.all(color: _gold.withValues(alpha: .45)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.card_giftcard_rounded, size: 18, color: _gold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(T('store_trial_title'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(T('store_trial_sub'),
              style: TextStyle(fontSize: 12, color: hint, height: 1.45)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: trialBusy ? null : _startTrial,
              style: FilledButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: const Color(0xFF20160A),
                minimumSize: const Size.fromHeight(42),
              ),
              child: Text(T('store_trial_start')),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final products = _products;
    final nextPrice = products.isEmpty
        ? 0
        : products.map((p) => (p['price'] as num).toInt()).reduce(math.min);
    final mult = data?['multiplier'] == true;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 14, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: Icon(Icons.arrow_forward_rounded, size: 22, color: hint),
                    ),
                    Expanded(
                      child: Text(T('store_title'),
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    if (loading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: loading && data == null
                    ? const Center(child: DairaLoader())
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 22),
                          children: [
                            if (failed)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextButton(
                                  onPressed: _load,
                                  child: Text(T('store_retry')),
                                ),
                              ),
                            _balanceCard(nextPrice, mult),
                            if (trial['eligible'] == true) ...[
                              const SizedBox(height: 12),
                              _trialCard(),
                            ],
                            const SizedBox(height: 12),
                            for (final p in products) ...[
                              _productCard(p),
                              const SizedBox(height: 10),
                            ],
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.only(right: 4, bottom: 7),
                              child: Text(T('store_points_from'),
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Theme.of(context).colorScheme.onSurface)),
                            ),
                            _earnChips(),
                            const SizedBox(height: 10),
                            _multiplierStrip(mult),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _balanceCard(int nextPrice, bool mult) {
    final hint = Theme.of(context).hintColor;
    final p = nextPrice == 0 ? 0.0 : _points / nextPrice;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            height: 88,
            child: CustomPaint(
              painter: _Gauge(p),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_n(_points),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text(T('store_point_unit'), style: TextStyle(fontSize: 9.5, color: hint)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(T('store_balance'), style: TextStyle(fontSize: 11.5, color: hint)),
                const SizedBox(height: 3),
                Text(
                  nextPrice == 0
                      ? T('store_no_products')
                      : (_points >= nextPrice
                          ? TP('store_can_buy', {'n': _n(nextPrice)})
                          : TP('store_need_more', {'n': _n(nextPrice - _points)})),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: kMint.withValues(alpha: mult ? .16 : .07),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: kMint.withValues(alpha: mult ? .35 : .12)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: mult ? kMintText : hint, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            mult ? TP('store_mult_on', {'n': _n(2)}) : TP('store_mult_off', {'n': _n(2)}),
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: mult ? kMintText : hint),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> p) {
    final price = (p['price'] as num).toInt();
    final kind = '${p['kind'] ?? 'item'}';
    final isPro = kind == 'pro';
    final isSub = kind == 'plus' || isPro;
    final hint = Theme.of(context).hintColor;
    final progress = price == 0 ? 0.0 : _points / price;
    final canBuy = _points >= price && !buying;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: kind == 'plus'
            ? LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [_gold.withValues(alpha: .20), Colors.white.withValues(alpha: .04)],
              )
            : null,
        color: kind == 'plus' ? null : Colors.white.withValues(alpha: .045),
        border: Border.all(
            color: _gold.withValues(alpha: isPro ? .55 : .30)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: CustomPaint(
                  painter: _Gauge(progress, stroke: 3),
                  child: Center(
                    child: Icon(
                      isPro
                          ? Icons.workspace_premium_rounded
                          : (isSub ? Icons.stars_rounded : Icons.card_giftcard_rounded),
                      size: 18,
                      color: _gold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p['name'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w700)),
                    // الشرايين تحت الاسم مش جنبه، عشان الاسم الإنجليزي الطويل ما يتقصّش.
                    if (isSub || isPro)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(spacing: 5, runSpacing: 4, children: [
                          if (isSub) _tag(TP('store_tag_days', {'n': _n(p['days'] ?? 30)}), _gold),
                          if (isPro) _tag(T('store_tag_top'), kMintText),
                        ]),
                      ),
                    if (('${p['description'] ?? ''}').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('${p['description']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: hint)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(_n(price),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: _gold)),
              const SizedBox(width: 3),
              Text(T('store_point_unit'), style: TextStyle(fontSize: 10, color: hint)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .07),
              color: _gold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            TP('store_progress', {'a': _n(_points), 'b': _n(price), 'c': _n(math.max(0, price - _points))}),
            style: TextStyle(fontSize: 10.5, color: hint),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: FilledButton(
              onPressed: canBuy ? () => _buy(p) : null,
              style: FilledButton.styleFrom(
                backgroundColor: kMint,
                disabledBackgroundColor: Colors.white.withValues(alpha: .07),
                disabledForegroundColor: hint,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
              ),
              child: Text(
                canBuy ? TP('store_buy_n', {'n': _n(price)}) : TP('store_short_n', {'n': _n(math.max(0, price - _points))}),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
        child: Text(label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      );

  Widget _earnChips() {
    final items = [
      (Icons.wb_sunny_outlined, '+${_n(10)}', T('store_earn_open')),
      (Icons.timer_outlined, '+${_n(5)}', T('store_earn_timer')),
      (Icons.forum_outlined, '+${_n(2)}', T('store_earn_action')),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
              child: Column(
                children: [
                  Icon(items[i].$1, size: 16, color: kMintText),
                  const SizedBox(height: 4),
                  Text(items[i].$2,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: kMintText)),
                  const SizedBox(height: 2),
                  Text(items[i].$3,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 10.5, color: Theme.of(context).hintColor)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _multiplierStrip(bool mult) => GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        child: Row(
          children: [
            const Icon(Icons.menu_book_rounded, size: 17, color: kMintText),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                T('store_double'),
                style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: mult ? kMint : kMint.withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(99)),
              child: Text('×${_n(2)}',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: mult ? const Color(0xFF06120D) : _ink)),
            ),
          ],
        ),
      );
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.product, required this.points});
  final Map<String, dynamic> product;
  final int points;

  @override
  Widget build(BuildContext context) {
    final price = (product['price'] as num).toInt();
    final after = points - price;
    final enough = after >= 0;
    final kind = '${product['kind'] ?? 'item'}';
    final hint = Theme.of(context).hintColor;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF121722),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(99)),
              ),
            ),
            Text(T('store_confirm_title'),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withValues(alpha: .28)),
              ),
              child: Row(
                children: [
                  Icon(
                    kind == 'pro'
                        ? Icons.workspace_premium_rounded
                        : (kind == 'plus' ? Icons.stars_rounded : Icons.card_giftcard_rounded),
                    size: 22,
                    color: _gold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${product['name'] ?? ''}',
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700)),
                        if (kind == 'plus' || kind == 'pro')
                          Text(TP('store_tag_days', {'n': _n(product['days'] ?? 30)}),
                              style: TextStyle(fontSize: 10.5, color: hint)),
                      ],
                    ),
                  ),
                  Text(TP('store_price_n', {'n': _n(price)}),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: _gold)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _kv(T('store_balance_now'), TP('store_price_n', {'n': _n(points)}), hint),
            const SizedBox(height: 6),
            _kv(T('store_after'), enough ? TP('store_price_n', {'n': _n(after)}) : T('store_not_enough'), hint,
                danger: !enough),
            if (!enough) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                decoration: BoxDecoration(
                  color: kDanger.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kDanger.withValues(alpha: .35)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 16, color: kDanger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(TP('store_short_hint', {'n': _n(price - points)}),
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ],
            if (kind == 'plus' || kind == 'pro') ...[
              const SizedBox(height: 10),
              Text(
                TP('store_no_renew', {'n': _n(product['days'] ?? 30)}),
                style: TextStyle(fontSize: 10.5, color: hint),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              width: double.infinity,
              child: FilledButton(
                onPressed: enough ? () => Navigator.pop(context, true) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: kMint,
                  disabledBackgroundColor: Colors.white.withValues(alpha: .07),
                  disabledForegroundColor: hint,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                ),
                child: Text(
                  enough ? TP('store_buy_n', {'n': _n(price)}) : T('store_not_enough'),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.white.withValues(alpha: .14)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                ),
                child: Text(T('cancel'),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v, Color hint, {bool danger = false}) => Row(
        children: [
          Text(k, style: TextStyle(fontSize: 11.5, color: hint)),
          const Spacer(),
          Text(v,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: danger ? kDanger : null)),
        ],
      );
}
