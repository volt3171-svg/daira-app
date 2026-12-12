import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'store.dart';

class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});
  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  Map<String, dynamic>? data;
  Map<String, dynamic> limits = {}, trial = {};
  bool startingTrial = false;
  bool loading = true, opening = false, failed = false;
  String kind = 'monthly';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final results = await Future.wait([
        s.api.myPlus(),
        s.api.plusPlanLimits(),
        s.api.plusTrialStatus(),
      ]);
      if (mounted)
        setState(() {
          data = results[0];
          limits = results[1];
          trial = results[2];
          loading = false;
          failed = false;
        });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = data == null;
      });
      toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _startTrial() async {
    if (startingTrial || opening) return;
    final s = context.read<AppState>();
    setState(() => startingTrial = true);
    try {
      await s.api.startPlusTrial();
      if (!mounted) return;
      setState(() => trial = {'eligible': false, 'active': true});
      await _load();
      await s.loadEntitlements();
      if (mounted)
        toast(context, s.t('plus_trial_started'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => startingTrial = false);
    }
  }

  Future<void> _pay(String plan) async {
    if (opening || startingTrial) return;
    final s = context.read<AppState>();
    setState(() => opening = true);
    try {
      final latest = await s.api.myPlus();
      if (!mounted) return;
      setState(() => data = latest);
      if (_pending(latest) || _price(latest, plan).isEmpty) return;
      final sent = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _PlusPayment(plan: plan, data: latest),
        ),
      );
      if (!mounted || sent != true) return;
      await _load();
      if (mounted) toast(context, s.t('plus_sent'), kind: ToastKind.done);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final x = data ?? {};
    final active = x['plan'] == 'monthly' || x['plan'] == 'quarterly';
    final current = x['plan'] == 'quarterly' ? 'quarterly' : 'monthly';
    final pending = _pending(x);
    final last = x['last_request'] as Map?;
    return _page(
      context,
      s.t('plus_title'),
      loading
          ? const Center(child: DairaLoader())
          : failed
          ? Center(
              child: TextButton(onPressed: _load, child: Text(s.t('retry'))),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                children: [
                  _storeEntry(context),
                  const SizedBox(height: 12),
                  if (active)
                    _accountCard(context, s, x, current, pending)
                  else
                    Row(
                      children: [
                        Icon(
                          Icons.person_rounded,
                          size: 15,
                          color: Theme.of(context).hintColor,
                        ),
                        const SizedBox(width: 6),
                        _hint(context, s.t('plus_current')),
                        const SizedBox(width: 6),
                        Text(
                          s.t('plus_free'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  SizedBox(height: active ? 12 : 10),
                  active
                      ? _activeDetails(context, s, x, pending)
                      : _offer(context, s, x, pending),
                  if (!active) ...[
                    const SizedBox(height: 12),
                    _comparison(context, s),
                  ],
                  if (last != null) ...[
                    const SizedBox(height: 12),
                    _requestCard(context, s, last),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _offer(
    BuildContext c,
    AppState s,
    Map<String, dynamic> x,
    bool pending,
  ) => _card(
    c,
    accent: true,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.stars_rounded, size: 20, color: kMint),
            const SizedBox(width: 8),
            _label(s.t('plus_short'), 19),
          ],
        ),
        const SizedBox(height: 3),
        _hint(c, s.t('plus_more_ai')),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: _wash(c, .05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              for (final value in ['monthly', 'quarterly'])
                Expanded(
                  child: _choice(
                    c,
                    _plan(s, value),
                    kind == value,
                    () => setState(() => kind = value),
                    compact: true,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _priceRow(c, s, x, kind, true),
        const SizedBox(height: 12),
        Divider(height: 1, color: _wash(c, .08)),
        const SizedBox(height: 10),
        ..._benefits(c, s),
        const SizedBox(height: 6),
        _hint(c, s.t('plus_rest_same')),
        const SizedBox(height: 14),
        _button(
          c,
          s.t('plus_continue'),
          opening || startingTrial || pending || _price(x, kind).isEmpty
              ? null
              : () => _pay(kind),
        ),
        const SizedBox(height: 8),
        Center(child: _hint(c, s.t('plus_manual_renew'))),
        if (trial['eligible'] == true && !pending) ...[
          const SizedBox(height: 14),
          Divider(height: 1, color: _wash(c, .08)),
          const SizedBox(height: 10),
          _button(
            c,
            s.t('plus_trial'),
            startingTrial || opening ? null : _startTrial,
            ghost: true,
          ),
          const SizedBox(height: 6),
          _hint(c, s.t('plus_trial_hint')),
        ],
      ],
    ),
  );

  Widget _storeEntry(BuildContext c) => _card(
    c,
    child: Row(
      children: [
        const Icon(Icons.storefront_rounded, size: 20, color: kPaidGold),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المتجر بالنقاط',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('بدّل نقاطك ببلس أو برو',
                  style: TextStyle(fontSize: 11.5, color: Theme.of(c).hintColor)),
            ],
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.push(
              c, MaterialPageRoute(builder: (_) => const StoreScreen())),
          style: FilledButton.styleFrom(
            backgroundColor: kMint,
            foregroundColor: const Color(0xFF06120D),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          ),
          child: const Text('افتح', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );

  Widget _accountCard(
    BuildContext c,
    AppState s,
    Map<String, dynamic> x,
    String current,
    bool pending,
  ) => _card(
    c,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.stars_rounded, size: 20, color: kMint),
            const SizedBox(width: 8),
            Expanded(
              child: _label(
                trial['active'] == true
                    ? s.t('plus_trial_active')
                    : '${s.t('plus_short')} ${_plan(s, current)}',
                16,
              ),
            ),
            _pill(
              c,
              '${s.t('plus_days_left')} ${_num(s, x['days_left'])} ${s.t('plus_day')}',
              true,
            ),
          ],
        ),
        if (DateTime.tryParse('${x['plan_until']}') case final date?) ...[
          const SizedBox(height: 4),
          _hint(
            c,
            '${s.t('plus_until')} ${MaterialLocalizations.of(c).formatShortDate(date.toLocal())}',
          ),
        ],
        const SizedBox(height: 12),
        _meter(c, s.t('plus_today'), x['daily_used'], x['daily_limit']),
        const SizedBox(height: 9),
        _meter(
          c,
          '${s.t('plus_period')} · ${_num(s, x['period_days'])} ${s.t('plus_day')}',
          x['period_used'],
          x['period_limit'],
        ),
        const SizedBox(height: 12),
        _button(
          c,
          s.t(trial['active'] == true ? 'plus_continue' : 'plus_renew_button'),
          opening || pending || _price(x, current).isEmpty
              ? null
              : () => _pay(current),
          ghost: true,
        ),
      ],
    ),
  );

  Widget _activeDetails(
    BuildContext c,
    AppState s,
    Map<String, dynamic> x,
    bool pending,
  ) => _card(
    c,
    accent: true,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(s.t('plus_details'), 15),
        const SizedBox(height: 8),
        ..._benefits(c, s),
        const SizedBox(height: 10),
        _priceRow(c, s, x, 'monthly', false),
        const SizedBox(height: 12),
        _button(
          c,
          s.t('plus_extend'),
          opening || pending || _price(x, 'quarterly').isEmpty
              ? null
              : () => _pay('quarterly'),
        ),
      ],
    ),
  );

  List<Widget> _benefits(BuildContext c, AppState s) {
    final items = [
      (limits['ai_plus_daily'], 'plus_benefit_daily'),
      (limits['ai_plus_monthly'], 'plus_benefit_month'),
      (limits['ai_plus_quarterly'], 'plus_benefit_quarter'),
    ];
    return [
      for (final (n, key) in items)
        if (n != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(Icons.check_rounded, size: 16, color: kMint),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(_fill(s, key, _num(s, n)), 13),
                      if (key == 'plus_benefit_daily' &&
                          limits['ai_free_daily'] != null)
                        _hint(
                          c,
                          _fill(
                            s,
                            'plus_benefit_free',
                            _num(s, limits['ai_free_daily']),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    ];
  }

  Widget _comparison(BuildContext c, AppState s) => _card(
    c,
    child: Column(
      children: [
        _compareRow(
          c,
          _label(s.t('plus_compare'), 13.5),
          s.t('plus_free'),
          s.t('plus_short'),
        ),
        const SizedBox(height: 8),
        for (final (label, free, plus) in [
          ('plus_row_day', limits['ai_free_daily'], limits['ai_plus_daily']),
          ('plus_row_30', limits['ai_free_monthly'], limits['ai_plus_monthly']),
          ('plus_row_90', null, limits['ai_plus_quarterly']),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _compareRow(
              c,
              Text(
                _displayPrice(s, s.t(label)),
                style: const TextStyle(fontSize: 12),
              ),
              _num(s, free),
              _num(s, plus),
            ),
          ),
      ],
    ),
  );
}

class _PlusPayment extends StatefulWidget {
  const _PlusPayment({required this.plan, required this.data});
  final String plan;
  final Map<String, dynamic> data;
  @override
  State<_PlusPayment> createState() => _PlusPaymentState();
}

class _PlusPaymentState extends State<_PlusPayment> {
  final ref = TextEditingController();
  late String method = _target(widget.data, 'vodafone').isEmpty
      ? 'instapay'
      : 'vodafone';
  String? proof;
  bool busy = false;

  @override
  void dispose() {
    ref.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final file = await s.api.pickImage();
      if (file == null || !mounted) return;
      final result = await s.api.uploadProof(file);
      if (mounted) setState(() => proof = result);
    } catch (_) {
      if (mounted)
        toast(context, s.t('plus_upload_fail'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _submit() async {
    final s = context.read<AppState>();
    final reference = ref.text.trim();
    if (reference.length < 4) {
      toast(context, s.t('plus_need_ref'), kind: ToastKind.error);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      await s.api.plusSubmit(widget.plan, method, reference, proof);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _copy(String target) async {
    await Clipboard.setData(ClipboardData(text: target));
    if (mounted)
      toast(
        context,
        context.read<AppState>().t('copied'),
        kind: ToastKind.done,
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final price = _price(widget.data, widget.plan);
    final displayPrice = _displayPrice(s, price);
    final target = _target(widget.data, method);
    return PopScope(
      canPop: !busy,
      child: _page(
        context,
        s.t('plus_pay_title'),
        ListView(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            _card(
              context,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(
                          '${s.t('plus_short')} · ${_plan(s, widget.plan)}',
                          14,
                        ),
                        const SizedBox(height: 2),
                        _hint(context, _days(s, widget.plan)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _priceText(context, s, price, size: 24),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _step(context, s, 1, s.t('plus_transfer_title')),
                  const SizedBox(height: 6),
                  _hint(context, _fill(s, 'plus_transfer_help', displayPrice)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _choice(
                          context,
                          s.t('plus_vodafone'),
                          method == 'vodafone',
                          busy
                              ? null
                              : () => setState(() => method = 'vodafone'),
                          icon: Icons.phone_android_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _choice(
                          context,
                          s.t('plus_instapay'),
                          method == 'instapay',
                          busy
                              ? null
                              : () => setState(() => method = 'instapay'),
                          icon: Icons.account_balance_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsetsDirectional.only(
                      start: 12,
                      end: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _wash(context, .05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (target.isEmpty ? kPink : kMint).withValues(
                          alpha: .35,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Text(
                              target.isEmpty ? s.t('plus_not_set') : target,
                              textDirection: target.isEmpty
                                  ? null
                                  : TextDirection.ltr,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (target.isNotEmpty)
                          IconButton(
                            tooltip: s.t('copied_copy'),
                            onPressed: busy ? null : () => _copy(target),
                            icon: const Icon(
                              Icons.copy_rounded,
                              size: 17,
                              color: kMint,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _step(context, s, 2, s.t('plus_transfer_details')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ref,
                    enabled: !busy,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: s.t('plus_ref'),
                      filled: true,
                      fillColor: _wash(context, .05),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : _pick,
                      icon: Icon(
                        proof == null
                            ? Icons.image_outlined
                            : Icons.check_circle_rounded,
                        size: 18,
                      ),
                      label: Text(
                        s.t(proof == null ? 'plus_proof_add' : 'plus_proof_ok'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _hint(context, s.t('plus_transfer_review')),
                ],
              ),
            ),
          ],
        ),
        backEnabled: !busy,
        footer: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          child: _button(
            context,
            busy
                ? s.t('plus_sending')
                : '${s.t('plus_send')} · $displayPrice ${s.t('plus_egp')}',
            busy || target.isEmpty || price.isEmpty ? null : _submit,
          ),
        ),
      ),
    );
  }
}

Widget _page(
  BuildContext c,
  String title,
  Widget body, {
  Widget? footer,
  bool backEnabled = true,
}) => Scaffold(
  body: SafeArea(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 14, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(c).backButtonTooltip,
                onPressed: backEnabled ? () => Navigator.maybePop(c) : null,
                icon: Icon(
                  Icons.arrow_forward_rounded,
                  size: 22,
                  color: Theme.of(c).hintColor,
                ),
              ),
              Expanded(child: _label(title, 17)),
            ],
          ),
        ),
        Expanded(child: body),
        if (footer != null) footer,
      ],
    ),
  ),
);

bool _pending(Map x) => (x['last_request'] as Map?)?['status'] == 'pending';
String _price(Map x, String kind) =>
    '${x[kind == 'quarterly' ? 'price_quarterly' : 'price_monthly'] ?? ''}'
        .trim();
String _target(Map x, String method) => '${x[method] ?? ''}'.trim();
String _plan(AppState s, String kind) => _displayPrice(
  s,
  s.t(kind == 'quarterly' ? 'plus_quarterly' : 'plus_monthly'),
);
String _days(AppState s, String kind) =>
    '${_num(s, kind == 'quarterly' ? 90 : 30)} ${s.t('plus_day')}';
String _num(AppState s, Object? n) => n == null ? '–' : _displayPrice(s, '$n');
String _displayPrice(AppState s, String v) => s.lang != 'ar'
    ? v
    : v.replaceAllMapped(
        RegExp('[0-9]'),
        (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
      );
String _fill(AppState s, String key, String v) => s.t(key).replaceAll('{n}', v);
Color _wash(BuildContext c, double opacity) =>
    Theme.of(c).colorScheme.onSurface.withValues(alpha: opacity);
Widget _label(String text, double size) => Text(
  text,
  style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
);
Widget _hint(BuildContext c, String text) => Text(
  text,
  style: TextStyle(fontSize: 12, height: 1.5, color: Theme.of(c).hintColor),
);
Widget _card(
  BuildContext c, {
  required Widget child,
  bool accent = false,
  EdgeInsets? padding,
}) => Container(
  padding: padding ?? const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Theme.of(c).brightness == Brightness.dark
        ? const Color(0xFF080A0F)
        : Theme.of(c).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: accent ? kMint.withValues(alpha: .35) : _wash(c, .07),
    ),
  ),
  child: child,
);
Widget _pill(BuildContext c, String label, bool accent) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: BoxDecoration(
    color: accent ? kMint.withValues(alpha: .14) : _wash(c, .06),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Text(
    label,
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: accent ? kMint : null,
    ),
  ),
);
Widget _button(
  BuildContext c,
  String label,
  VoidCallback? onTap, {
  bool ghost = false,
}) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: ghost ? _wash(c, .07) : kMint,
      foregroundColor: ghost ? Theme.of(c).colorScheme.onSurface : kFabInk,
    ),
    onPressed: onTap,
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
    ),
  ),
);
Widget _choice(
  BuildContext c,
  String label,
  bool selected,
  VoidCallback? onTap, {
  bool compact = false,
  IconData? icon,
}) {
  final radius = BorderRadius.circular(compact ? 9 : 12);
  return Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 34 : 42),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: selected
                ? kMint.withValues(alpha: .14)
                : (compact ? Colors.transparent : _wash(c, .04)),
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? kMint
                  : (compact ? Colors.transparent : _wash(c, .12)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? kMint : Theme.of(c).hintColor,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? kMint : null,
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

Widget _priceText(
  BuildContext c,
  AppState s,
  String price, {
  double size = 40,
  String? duration,
}) => Wrap(
  crossAxisAlignment: WrapCrossAlignment.end,
  spacing: 5,
  children: [
    Text(
      price.isEmpty ? '–' : _displayPrice(s, price),
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, height: 1),
    ),
    Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: _hint(
        c,
        duration == null ? s.t('plus_egp') : '${s.t('plus_egp')} / $duration',
      ),
    ),
  ],
);
Widget _priceRow(BuildContext c, AppState s, Map x, String kind, bool accent) {
  final q = _price(x, 'quarterly');
  return Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: _priceText(c, s, _price(x, kind), duration: _days(s, kind)),
      ),
      if (q.isNotEmpty && kind != 'quarterly') ...[
        const SizedBox(width: 8),
        Flexible(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: 1,
            child: _pill(
              c,
              _fill(s, 'plus_quarter_tag', _displayPrice(s, q)),
              accent,
            ),
          ),
        ),
      ],
    ],
  );
}

Widget _compareRow(BuildContext c, Widget label, String free, String plus) =>
    Row(
      children: [
        Expanded(flex: 4, child: label),
        Expanded(
          flex: 2,
          child: Text(
            free,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Theme.of(c).hintColor),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            plus,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: kMint,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
Widget _meter(BuildContext c, String label, Object? used, Object? limit) {
  final n = used is num ? used : null, max = limit is num ? limit : null;
  final p = n == null || max == null || max <= 0
      ? 0.0
      : (n / max).clamp(0.0, 1.0);
  return Column(
    children: [
      Row(
        children: [
          Expanded(child: _label(label, 11.5)),
          Text(
            '${n ?? '–'} / ${max ?? '–'}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      const SizedBox(height: 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: p,
          minHeight: 7,
          backgroundColor: _wash(c, .08),
          valueColor: AlwaysStoppedAnimation(p >= .9 ? kPink : kMint),
        ),
      ),
    ],
  );
}

Widget _step(BuildContext c, AppState s, int n, String label) => Row(
  children: [
    Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: n == 1 ? kMint : _wash(c, .12),
        shape: BoxShape.circle,
      ),
      child: Text(
        _num(s, n),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: n == 1 ? kFabInk : null,
        ),
      ),
    ),
    const SizedBox(width: 8),
    Expanded(child: _label(label, 14)),
  ],
);
Widget _requestCard(BuildContext c, AppState s, Map last) {
  final pending = last['status'] == 'pending',
      ok = last['status'] == 'approved';
  final subtitle = pending ? s.t('plus_pending_sub') : '${last['note'] ?? ''}';
  return _card(
    c,
    child: Row(
      children: [
        Icon(
          pending
              ? Icons.hourglass_top_rounded
              : ok
              ? Icons.check_circle_rounded
              : Icons.cancel_rounded,
          color: pending
              ? kAmber
              : ok
              ? kMint
              : kPink,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                s.t(
                  pending
                      ? 'plus_pending'
                      : ok
                      ? 'plus_approved'
                      : 'plus_rejected',
                ),
                14,
              ),
              if (subtitle.isNotEmpty) _hint(c, subtitle),
            ],
          ),
        ),
      ],
    ),
  );
}
