import 'package:flutter/material.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import '../strings.dart';

/// شكل بروفايل الصديق. نفس البيانات في التلاتة، والفرق في الترتيب والتأكيد.
enum FriendProfileStyle {
  /// مرتب: الصورة في النص والاسم تحتها، والتفاصيل شرايط صغيرة، والأزرار تحت.
  tidy,

  /// كارت معلومات: كل حاجة جوه كارت واحد بعنوان وقيمة.
  card,

  /// أغنى: هيدر ملوّن وفيه الصورة والاسم، وتحته أرقام على شكل مربعات.
  rich,

  /// الشكل اللي المستخدم اختاره: صورة كبيرة، الاسم والشارة، سطر المدينة والمدرسة،
  /// ٣ أرقام، وزرار رسالة عريض جنبه زرار مشاركة. الحظر والإبلاغ في قائمة صغيرة.
  visitor,
}

const _arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// بروفايل أي حد غيرك: بياخد بياناته من get_user، والشكل بيتحدد من برّه.
class FriendProfileView extends StatelessWidget {
  const FriendProfileView({
    super.key,
    required this.u,
    this.style = FriendProfileStyle.tidy,
    this.onMessage,
    this.onBlock,
    this.onReport,
    this.onShare,
    this.appBarActions = const [],
  });

  final Map<String, dynamic> u;
  final FriendProfileStyle style;
  final VoidCallback? onMessage;
  final VoidCallback? onBlock;
  final VoidCallback? onReport;
  final VoidCallback? onShare;
  final List<Widget> appBarActions;

  bool get blocked => u['blocked'] == true;
  String get name => '${u['name'] ?? ''}'.trim();
  String get username => '${u['username'] ?? ''}'.trim();
  String get bio => '${u['bio'] ?? ''}'.trim();
  String get city => '${u['city'] ?? ''}'.trim();
  String get school => '${u['school'] ?? ''}'.trim();
  /// النقط والخطة وتاريخ العضوية بتيجي من السيرفر للأصدقاء أو لصاحب الحساب بس،
  /// وغير كده بتبقى فاضية، فالشاشة بتخفي المربعات والبادج.
  int? get points => (u['points'] as num?)?.toInt();
  String get plan => '${u['plan'] ?? ''}'.trim();
  bool get showStats => points != null || memberSince.isNotEmpty;

  /// «عضو من مارس ٢٠٢٦» من تاريخ إنشاء الحساب.
  String get memberSince {
    final d = DateTime.tryParse('${u['created_at'] ?? ''}');
    if (d == null) return '';
    return '${_arMonths[d.month - 1]} ${arNum(d.year)}';
  }

  String get planLabel => T(switch (plan) {
        'plus' => 'adm_plan_plus',
        'pro' => 'adm_plan_pro',
        _ => 'adm_plan_free',
      });

  Color get planColor => switch (plan) {
        'plus' => kSlate,
        'pro' => kAmber,
        _ => kInk.withValues(alpha: 0.55),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: [
        if (style == FriendProfileStyle.visitor) _menu(context),
        ...appBarActions,
      ]),
      body: LayoutBuilder(builder: (c, box) {
        final children = switch (style) {
          FriendProfileStyle.tidy => _tidy(c),
          FriendProfileStyle.card => _card(c),
          FriendProfileStyle.rich => _rich(c),
          FriendProfileStyle.visitor => _visitor(c),
        };
        // المحتوى بيتوسّط رأسياً عشان الشاشة ما تبقاش نصها فراغ.
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, style == FriendProfileStyle.visitor ? 18 : 8, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 32),
            child: Column(
              mainAxisAlignment: style == FriendProfileStyle.visitor ? MainAxisAlignment.start : MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------- شكل ١

  List<Widget> _tidy(BuildContext context) {
    final t = Theme.of(context);
    return [
      Center(child: Hero(tag: 'u-${u['id']}', child: DairaAvatar(photo: u['photo'], name: name, size: 84))),
      const SizedBox(height: 12),
      Center(child: nameWithBadge(name, kind: '${u['verified_kind'] ?? ''}', align: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
      if (username.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text('\u200E@$username',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: t.hintColor)),
        ),
      const SizedBox(height: 8),
      Center(child: _planBadge(small: true)),
      const SizedBox(height: 10),
      Center(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            if (city.isNotEmpty) _chip(Icons.location_on_rounded, city),
            if (school.isNotEmpty) _chip(Icons.school_rounded, school),
          ],
        ),
      ),
      if (bio.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(bio, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: t.hintColor)),
        ),
      if (showStats) ...[
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: glassCardDecoration(context, 18),
          child: Row(children: [
            if (points != null) Expanded(child: _tile(context, T('fp_points'), '${qty(points)}')),
            if (points != null && memberSince.isNotEmpty)
              Container(width: 1, height: 30, color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
            if (memberSince.isNotEmpty) Expanded(child: _tile(context, T('member_since'), memberSince)),
          ]),
        ),
      ],
      const SizedBox(height: 18),
      ..._actions(context),
    ];
  }

  // ---------------------------------------------------------------- شكل ٢

  List<Widget> _card(BuildContext context) {
    final t = Theme.of(context);
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        decoration: glassCardDecoration(context, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Hero(tag: 'u-${u['id']}', child: DairaAvatar(photo: u['photo'], name: name, size: 64)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                nameWithBadge(name, kind: '${u['verified_kind'] ?? ''}',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                if (username.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('\u200E@$username',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.hintColor)),
                  ),
                const SizedBox(height: 6),
                _planBadge(),
              ]),
            ),
          ]),
          const SizedBox(height: 6),
          if (city.isNotEmpty) _kv(context, Icons.location_on_rounded, T('fp_city'), city),
          if (school.isNotEmpty) _kv(context, Icons.school_rounded, T('fp_school'), school),
          if (points != null) _kv(context, Icons.stars_rounded, T('fp_points'), '${qty(points)}'),
          if (bio.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Text(bio, maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, height: 1.55, color: t.hintColor)),
            ),
        ]),
      ),
      const SizedBox(height: 18),
      ..._actions(context),
    ];
  }

  // ---------------------------------------------------------------- شكل ٣

  List<Widget> _rich(BuildContext context) {
    final t = Theme.of(context);
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [accentOn(context).withValues(alpha: 0.22), accentOn(context).withValues(alpha: 0.02)],
          ),
          border: Border.all(color: accentOn(context).withValues(alpha: 0.28)),
        ),
        child: Column(children: [
          Row(children: [
            Hero(tag: 'u-${u['id']}', child: DairaAvatar(photo: u['photo'], name: name, size: 72)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                nameWithBadge(name, kind: '${u['verified_kind'] ?? ''}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                if (username.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('\u200E@$username',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.hintColor)),
                  ),
                const SizedBox(height: 6),
                _planBadge(),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            if (points != null) Expanded(child: _stat(context, '${qty(points)}', T('fp_points'))),
            if (points != null) _vline(context),
            if (plan.isNotEmpty) Expanded(child: _stat(context, planLabel, T('fp_plan'))),
            if (memberSince.isNotEmpty) ...[
              _vline(context),
              Expanded(child: _stat(context, memberSince, T('member_since'))),
            ],
          ]),
          const SizedBox(height: 10),
        ]),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (city.isNotEmpty) _chip(Icons.location_on_rounded, city),
        if (school.isNotEmpty) _chip(Icons.school_rounded, school),
      ]),
      if (bio.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(bio, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: t.hintColor)),
        ),
      const SizedBox(height: 18),
      ..._actions(context),
    ];
  }

  // ---------------------------------------------------------------- قطع مشتركة

  List<Widget> _actions(BuildContext context) {
    final s = Theme.of(context);
    return [
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
        icon: const Icon(Icons.chat_rounded, size: 20),
        label: Text(T('message'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        onPressed: blocked ? null : onMessage,
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: kPink,
              side: BorderSide(color: kPink.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.block_rounded, size: 18),
            label: Text(T(blocked ? 'unblock' : 'block'), maxLines: 1, overflow: TextOverflow.ellipsis),
            onPressed: onBlock,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: s.hintColor,
              side: BorderSide(color: s.hintColor.withValues(alpha: 0.35)),
            ),
            icon: const Icon(Icons.flag_rounded, size: 18),
            label: Text(T('report'), maxLines: 1, overflow: TextOverflow.ellipsis),
            onPressed: onReport,
          ),
        ),
      ]),
    ];
  }

  Widget _chip(IconData i, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: accentNow.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: accentNow.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 15, color: accentNow),
          const SizedBox(width: 5),
          // اسم مدرسة طويل كان بيطلع برّه الشيبس، فبنقصّه بنقط.
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      );

  Widget _planBadge({bool small = false}) {
    // الخطة المجانية مابتظهرش كبادج خالص، بلس وبرو بس.
    if (plan.isEmpty || plan == 'free') return const SizedBox.shrink();
    return Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 8 : 10, vertical: small ? 3 : 5),
        decoration: BoxDecoration(
          color: planColor.withValues(alpha: plan == 'free' ? 0.10 : 0.16),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: planColor.withValues(alpha: 0.45)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.workspace_premium_rounded, size: small ? 12 : 14, color: planColor),
          SizedBox(width: small ? 3 : 4),
          Text(planLabel,
              style: TextStyle(fontSize: small ? 10.5 : 11.5, fontWeight: FontWeight.w800, color: planColor)),
        ]),
      );
  }

  Widget _kv(BuildContext context, IconData i, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Icon(i, size: 17, color: accentOn(context)),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          const Spacer(),
          Flexible(
            child: Text(value, textAlign: TextAlign.left, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      );

  Widget _tile(BuildContext context, String label, String value) => Column(children: [
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
      ]);

  Widget _stat(BuildContext context, String value, String label) => Column(children: [
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
      ]);

  // ---------------------------------------------------------------- شكل الزائر

  String get _place {
    final parts = [city, school].where((e) => e.isNotEmpty).toList();
    return parts.join(' · ');
  }

  int? get daysOnApp {
    final direct = u['days'];
    if (direct is num) return direct.toInt();
    final d = DateTime.tryParse('${u['created_at'] ?? ''}');
    if (d == null) return null;
    final n = DateTime.now().difference(d).inDays;
    return n < 0 ? 0 : n + 1;
  }

  int? get friendsCount {
    final v = u['friends_count'] ?? u['friends'] ?? u['friend_count'];
    if (v is num) return v.toInt();
    if (v is List) return v.length;
    return null;
  }

  List<Widget> _visitor(BuildContext context) {
    final t = Theme.of(context);
    // الترتيب من ناحية البداية: النقط، بعدين الأصحاب، بعدين اليوم
    // (في العربي: النقط على اليمين واليوم على الشمال) — زي صورة المستخدم.
    final stats = <Widget>[
      if (points != null) _vstat(context, qty(points), T('fp_points')),
      if (friendsCount != null) _vstat(context, arNum(friendsCount!), T('fp_friends')),
      if (daysOnApp != null) _vstat(context, arNum(daysOnApp!), T('fp_days')),
    ];
    return [
      const SizedBox(height: 10),
      Center(child: Hero(tag: 'u-${u['id']}', child: DairaAvatar(photo: u['photo'], name: name, size: 92))),
      const SizedBox(height: 16),
      Center(child: nameWithBadge(name, kind: '${u['verified_kind'] ?? ''}', align: TextAlign.center,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
      // اليوزر تحت الاسم على طول: سطر واحد صغير باهت، ومحاذي للاسم في النص،
      // وسايب مسافة ٣ تحت الاسم و٤ قبله المكان عشان الكتلة تبقى متساوية.
      if (username.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text('\u200E@$username',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w600, color: t.hintColor)),
        ),
      if (_place.isNotEmpty)
        Padding(
          padding: EdgeInsets.only(top: username.isNotEmpty ? 4 : 8),
          child: Text(_place, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, height: 1.3, color: t.hintColor)),
        ),
      if (bio.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(bio, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.5, color: t.hintColor)),
        ),
      if (stats.isNotEmpty) ...[
        const SizedBox(height: 26),
        Row(children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: stats[i]),
          ],
        ]),
      ],
      const SizedBox(height: 24),
      // زرار المشاركة على الشمال فيزيائيًا في اللغتين، والزرار الأزرق على يمينه.
      Row(textDirection: TextDirection.ltr, children: [
        if (onShare != null) ...[
          _squareButton(context, Icons.ios_share_rounded, onShare!),
          const SizedBox(width: 12),
        ],
        Expanded(child: _messageButton(context)),
      ]),
    ];
  }

  Widget _vstat(BuildContext context, String value, String label) => Column(children: [
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.15)),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
      ]);

  // الأيقونة بلون متضاد مع الكارت نفسه، مش لون ثابت: الكارت في الوضع الفاتح
  // (الزجاج) بيبقى فاتح جدًا، فالأبيض عليه كان بيختفي.
  Widget _squareButton(BuildContext context, IconData icon, VoidCallback tap) {
    // لون الأيقونة بيتبع وضع الشاشة: kInk فاتح (للأسطح الغامقة) وkOnWhite غامق
    // (للأسطح الفاتحة). قبل كده كان kInk في الحالتين، فكان بيختفي في الوضع الفاتح.
    final fg = Theme.of(context).brightness == Brightness.dark ? kInk : kOnWhite;
    return Material(
      color: glassCardDecoration(context, 16).color ?? Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: tap,
        child: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.35))),
          child: Icon(icon, size: 20, color: fg),
        ),
      ),
    );
  }

  Widget _messageButton(BuildContext context) => SizedBox(
        height: 48,
        child: FilledButton(
          onPressed: blocked ? null : onMessage,
          style: FilledButton.styleFrom(
            backgroundColor: kSealGold,
            foregroundColor: kInk,
            side: BorderSide.none,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontFamily: kAppFont, fontFamilyFallback: kAppFallback, fontSize: 15, fontWeight: FontWeight.w800),
          ),
          child: Text(T('fp_message')),
        ),
      );

  /// قائمة صغيرة للحظر والإبلاغ — لازم تفضل موجودة لسياسة جوجل بلاي.
  Widget _menu(BuildContext context) => IconButton(
        tooltip: T('more'),
        icon: const Icon(Icons.more_horiz_rounded),
        onPressed: () async {
          final act = await showModalBottomSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              decoration: glassCardDecoration(context, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 12),
                if (onShare != null) _menuTile(context, Icons.ios_share_rounded, T('share'), () => Navigator.pop(context, 'share')),
                if (onReport != null) _menuTile(context, Icons.flag_rounded, T('report'), () => Navigator.pop(context, 'report')),
                if (onBlock != null)
                  _menuTile(context, Icons.block_rounded, blocked ? T('unblock') : T('block'), () => Navigator.pop(context, 'block'), danger: !blocked),
              ]),
            ),
          );
          if (act == 'share') onShare?.call();
          if (act == 'report') onReport?.call();
          if (act == 'block') onBlock?.call();
        },
      );

  Widget _menuTile(BuildContext context, IconData icon, String label, VoidCallback tap, {bool danger = false}) => ListTile(
        leading: Icon(icon, size: 20, color: danger ? kDanger : null),
        title: Text(label, style: TextStyle(fontSize: 14, color: danger ? kDanger : null)),
        onTap: tap,
      );

  Widget _vline(BuildContext context) =>
      Container(width: 1, height: 26, color: Theme.of(context).dividerColor.withValues(alpha: 0.4));
}
