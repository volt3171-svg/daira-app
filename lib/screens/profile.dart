import '../push.dart';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../share_sheet.dart';
import '../glass_theme.dart';
import 'image_viewer.dart';
import 'store.dart';
import 'people.dart';
import 'settings_v2.dart';
import 'my_places.dart';
import 'mentors.dart';
import 'invite.dart';
import 'chat.dart';
import 'ai.dart';
import 'challenges.dart';
import 'football.dart';
import 'spots.dart';
import '../strings.dart';
import '../maps_link.dart';
import 'friend_profile.dart';
import 'profile_info.dart';
import '../ink_switch.dart';

class ProfileTab extends StatelessWidget {
  final PushService? push;
  const ProfileTab({super.key, this.push});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me!;
    final t = Theme.of(context);
    final bio = '${me['bio'] ?? ''}'.trim();
    final where = [
      '${me['school'] ?? ''}'.trim(),
      '${me['city'] ?? ''}'.trim(),
    ].where((x) => x.isNotEmpty).join(' · ');
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: s.refreshMe,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            children: [
              Row(
                children: [
                  Text(
                    T('profile'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SettingsV2(push: push)),
                    ),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cardColorOf(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.settings_rounded, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: () {
                    final ph = '${me['photo'] ?? ''}';
                    if (ph.isNotEmpty)
                      openImageViewer(context, ph, bucket: 'avatars');
                  },
                  child: DairaAvatar(
                    photo: me['photo'],
                    name: '${me['name'] ?? ''}',
                    size: 95,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: nameWithBadge(
                  '${me['name'] ?? ''}',
                  kind: '${me['verified_kind'] ?? ''}',
                  badge: 17,
                  align: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (kProfileInfoDesign == 0) ...[
                if (where.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => openInMaps(context, address: where),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                where,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: t.hintColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.north_east_rounded,
                                size: 12,
                                color: t.hintColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 2),
                _usernameLine(context, s, me),
                if (bio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      bio,
                      textAlign: bioIsLatin(bio)
                          ? TextAlign.left
                          : TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: bioIsLatin(bio) ? TextDirection.ltr : null,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: t.hintColor,
                      ),
                    ),
                  ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ProfileInfoDesign(
                    design: kProfileInfoDesign,
                    username: '${me['username'] ?? ''}'.trim(),
                    school: '${me['school'] ?? ''}'.trim(),
                    city: '${me['city'] ?? ''}'.trim(),
                    bio: bio,
                    onUsername: () async {
                      if (await showUsernameDialog(context)) s.refreshMe();
                    },
                    onMap: () => openInMaps(context, address: where),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _action(
                    context,
                    Icons.edit_rounded,
                    T('edit_word'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  _action(
                    context,
                    Icons.ios_share_rounded,
                    T('share_word'),
                    () => _shareProfile(context, s),
                  ),
                  const SizedBox(width: 24),
                  _action(
                    context,
                    Icons.person_add_alt_1_rounded,
                    T('invite_friends'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const InviteScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const SizedBox(height: 14),
              const _ProfileStats(),
              const SizedBox(height: 14),
              const SizedBox(height: 16),
              Row(
                children: [
                  _circle(
                    context,
                    Icons.event_available_rounded,
                    s.t('my_bookings'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyBookingsScreen(),
                      ),
                    ),
                  ),
                  _circle(
                    context,
                    Icons.favorite_rounded,
                    T('my_favs'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyFavoriteSpotsScreen(),
                      ),
                    ),
                  ),
                  _circle(
                    context,
                    Icons.menu_book_rounded,
                    T('ai_library'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AiLibraryScreen(),
                      ),
                    ),
                  ),
                  _circle(
                    context,
                    Icons.storefront_rounded,
                    T('store_word'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StoreScreen()),
                    ),
                  ),
                  _circle(
                    context,
                    Icons.military_tech_rounded,
                    T('my_badge'),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChallengesScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.storefront_rounded,
                    color: accentOn(context),
                  ),
                  title: Text(
                    T('my_places'),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    T('about_you_hint'),
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyPlacesScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.people_alt_rounded,
                    color: accentOn(context),
                  ),
                  title: Text(
                    s.t('people'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    s.t('search_people'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PeopleScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.school_outlined,
                    color: accentOn(context),
                  ),
                  title: Text(
                    T('mentors_word'),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    T('mentors_help'),
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MentorsScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareProfile(BuildContext c, AppState s) async {
    try {
      final inv = await s.api.myInvite();
      final code = '${inv['code'] ?? ''}'.trim();
      if (code.isEmpty) {
        if (c.mounted) toast(c, T('no_invite_code_yet'), kind: ToastKind.error);
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          text: '${s.t('invite_share_msg')}$code',
          subject: s.t('invite_title'),
        ),
      );
    } catch (_) {
      if (c.mounted) toast(c, T('share_fail'), kind: ToastKind.error);
    }
  }

  /// زرار دايرا صغير تحت البايو.
  Widget _action(
    BuildContext c,
    IconData i,
    String label,
    VoidCallback onTap,
  ) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Column(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: cardColorOf(c),
            shape: BoxShape.circle,
          ),
          child: Icon(i, size: 21, color: accentOn(c)),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  /// دايرا صغيرة للأقسام السريعة تحت الأرقام.
  Widget _circle(
    BuildContext c,
    IconData i,
    String label,
    VoidCallback onTap,
  ) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: cardColorOf(c),
              shape: BoxShape.circle,
            ),
            child: Icon(i, color: accentOn(c), size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

  /// @username directly under the display name, tappable to change it.
  Widget _usernameLine(BuildContext c, AppState s, Map<String, dynamic> me) {
    final u = '${me['username'] ?? ''}'.trim();
    final has = u.isNotEmpty;
    return Center(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          if (await showUsernameDialog(c)) s.refreshMe();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                has ? '@$u' : s.t('set_username'),
                textDirection: has ? TextDirection.ltr : null,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: has ? Theme.of(c).hintColor : accentOn(c),
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                has ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                size: 13,
                color: has ? Theme.of(c).hintColor : accentOn(c),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الصورة الكبيرة محاطة بحلقة كريمية، والنقطة الدهبي تقفل الفتحة فوق يمين.
class _Stat {
  final String value;
  final String label;
  final VoidCallback? onTap;
  const _Stat(this.value, this.label, [this.onTap]);
}

/// أربع أرقام في سطر واحد بفواصل رقيقة. الصفر مايظهرش.
class _ProfileStats extends StatefulWidget {
  const _ProfileStats();
  @override
  State<_ProfileStats> createState() => _ProfileStatsState();
}

class _ProfileStatsState extends State<_ProfileStats> {
  int? mins;
  int? matches;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final h = await s.api.homeSummary();
      if (mounted)
        setState(() => mins = (h['study_today'] as num?)?.toInt() ?? 0);
    } catch (_) {}
    try {
      final b = await s.api.myBookings();
      if (mounted)
        setState(
          () =>
              matches = b.where((x) => '${x['status']}' != 'cancelled').length,
        );
    } catch (_) {}
  }

  String _hours(int m) {
    final h = m / 60;
    return h == h.roundToDouble() ? '${h.round()}' : h.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final pts = (s.me?['points'] as num?)?.toInt() ?? 0;
    final m = mins ?? 0;
    final items = <_Stat>[
      _Stat(
        m >= 60 ? qty(_hours(m)) : qty(m),
        m >= 60 ? T('hour_of_study') : T('minute_of_study'),
      ),
      _Stat(qty(matches ?? 0), T('matches')),
      _Stat(qty(0), T('your_rating')),
      _Stat(
        qty(pts),
        T('point_word'),
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PointsLogScreen()),
        ),
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: glassCardDecoration(context, 22),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 32,
                color: t.dividerColor.withValues(alpha: .45),
              ),
            Expanded(
              child: InkWell(
                onTap: items[i].onTap,
                child: Column(
                  children: [
                    Text(
                      items[i].value,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i].label,
                      style: TextStyle(
                        fontSize: 11,
                        color: t.hintColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// سجل النقاط: الرصيد فوق، وتحته كل حركة على النقط بالتاريخ والسبب.
class PointsLogScreen extends StatefulWidget {
  const PointsLogScreen({super.key, this.debugData});

  /// بيانات جاهزة للرندر في الاختبارات بس.
  final Map<String, dynamic>? debugData;

  @override
  State<PointsLogScreen> createState() => _PointsLogScreenState();
}

class _PointsLogScreenState extends State<PointsLogScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    final d = widget.debugData;
    if (d != null) {
      data = d;
      loading = false;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.myPointsLog();
      if (!mounted) return;
      setState(() {
        data = r;
        loading = false;
        failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = data == null;
      });
    }
  }

  int get _points => ((data?['points'] as num?) ?? 0).toInt();

  List<Map<String, dynamic>> get _rows => ((data?['log'] as List?) ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  /// سبب الحركة بالعربي + الأيقونة بتاعتها.
  (String, IconData) _meta(String reason) {
    switch (reason) {
      case 'open':
        return (T('pr_open'), Icons.bolt_rounded);
      case 'active':
        return (T('pr_active'), Icons.timelapse_rounded);
      case 'interact':
        return (T('pr_interact'), Icons.forum_rounded);
      case 'referral':
        return (T('pr_referral'), Icons.card_giftcard_rounded);
      case 'referral_reversed':
        return (T('pr_referral_rev'), Icons.card_giftcard_rounded);
      case 'study_hour':
        return (T('pr_study_hour'), Icons.timer_outlined);
    }
    if (reason.startsWith('buy:')) {
      final k = reason.substring(4);
      return (
        k == 'plus'
            ? T('pr_buy_plus')
            : k == 'pro'
            ? T('pr_buy_pro')
            : T('pr_buy_store'),
        Icons.shopping_bag_rounded,
      );
    }
    return (reason.isEmpty ? T('pr_adjust') : reason, Icons.tune_rounded);
  }

  String _dayLabel(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return T('pr_today');
    if (diff == 1) return T('pr_yesterday');
    return '${arNum(d.day)} ${monthName(d.month)}';
  }

  Widget _balanceCard(BuildContext c) {
    final hint = Theme.of(c).hintColor;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kPaidGold.withValues(alpha: .16),
            ),
            child: const Icon(Icons.stars_rounded, color: kPaidGold, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T('pr_balance'),
                  style: TextStyle(fontSize: 11.5, color: hint),
                ),
                const SizedBox(height: 2),
                Text(
                  '${qty(_points)} ${T('point_word')}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> r) {
    final delta = ((r['delta'] as num?) ?? 0).toInt();
    final (label, icon) = _meta('${r['reason'] ?? ''}');
    final up = delta > 0;
    final color = up ? kMint : kPink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .14),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fmtTime('${r['created_at'] ?? ''}'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${up ? '+' : '-'}${arNum(delta.abs())}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final rows = _rows;
    final children = <Widget>[
      _balanceCard(context),
      const SizedBox(height: 12),
    ];
    if (rows.isEmpty) {
      children.add(const SizedBox(height: 30));
      children.add(
        EmptyState(
          Icons.receipt_long_rounded,
          'لسه مفيش حركة على نقاطك.\nافتح التطبيق كل يوم، ذاكر، واتفاعل — والنقط هتتجمع هنا.',
        ),
      );
    } else {
      String? last;
      for (final r in rows) {
        final d = DateTime.tryParse(
          '${r['created_at']}'.replaceFirst(' ', 'T'),
        )?.toLocal();
        final key = d == null ? '' : '${d.year}-${d.month}-${d.day}';
        if (key != last) {
          last = key;
          children.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
              child: Text(
                _dayLabel(d),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
          );
        }
        children.add(_row(r));
      }
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(s.t('points_history'))),
      body: loading
          ? const Center(child: DairaLoader())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 26),
                children: [
                  if (failed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextButton(
                        onPressed: _load,
                        child: Text(T('pr_retry')),
                      ),
                    ),
                  ...children,
                ],
              ),
            ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final name = TextEditingController(
    text: context.read<AppState>().me!['name'],
  );
  late final bio = TextEditingController(
    text: context.read<AppState>().me!['bio'],
  );
  late final city = TextEditingController(
    text: context.read<AppState>().me!['city'],
  );
  late final school = TextEditingController(
    text: context.read<AppState>().me!['school'],
  );
  bool busy = false;

  Future<void> photo() async {
    final s = context.read<AppState>();
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 80,
    );
    if (x == null) return;
    try {
      s.setMe(await s.api.setPhoto(x));
      if (mounted) toast(context, s.t('photo_uploaded'), kind: ToastKind.done);
    } catch (e) {
      if (mounted)
        toast(context, s.t('photo_save_fail'), kind: ToastKind.error);
    }
  }

  Future<void> save() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      s.setMe(
        await s.api.updateProfile(
          name: name.text,
          bio: bio.text,
          city: city.text,
          school: school.text,
        ),
      );
      if (mounted) {
        toast(context, s.t('saved'), kind: ToastKind.done);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('edit_profile'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(
              children: [
                Avatar(photo: s.me!['photo'], name: s.me!['name'], size: 100),
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.surface,
                        width: 2,
                      ),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                      onPressed: photo,
                      icon: const Icon(
                        Icons.photo_camera_rounded,
                        size: 13,
                        color: kPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: photo, child: Text(s.t('change_photo'))),
          const SizedBox(height: 8),
          TextField(
            controller: name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: s.t('name'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bio,
            maxLength: 200,
            maxLines: 3,
            decoration: InputDecoration(labelText: s.t('bio')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: city,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: s.t('city'),
              hintText: s.t('city_hint'),
              counterText: '',
              prefixIcon: const Icon(Icons.location_on_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: school,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: s.t('school'),
              hintText: s.t('school_hint'),
              counterText: '',
              prefixIcon: const Icon(Icons.school_rounded),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : save, child: Text(s.t('save'))),
        ],
      ),
    );
  }
}

class BlockedScreen extends StatefulWidget {
  const BlockedScreen({super.key});
  @override
  State<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends State<BlockedScreen> {
  List<dynamic>? list;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await context.read<AppState>().api.myBlocked();
    if (mounted) setState(() => list = r);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('blocked_users'))),
      body: list == null
          ? const Center(child: DairaLoader())
          : list!.isEmpty
          ? EmptyState(Icons.block_rounded, s.t('blocked_empty'))
          : ListView(
              children: list!
                  .map(
                    (u) => ListTile(
                      leading: Avatar(photo: u['photo'], name: u['name']),
                      title: Text(u['name']),
                      trailing: TextButton(
                        onPressed: () async {
                          await s.api.unblock('${u['id']}');
                          load();
                        },
                        child: Text(s.t('unblock')),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class UserProfileScreen extends StatefulWidget {
  final String userId;
  const UserProfileScreen({super.key, required this.userId});
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? u;
  String? err;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.userCard(widget.userId);
      final c = await s.api.userCounts(widget.userId);
      if (mounted)
        setState(
          () => u = {
            ...Map<String, dynamic>.from(r),
            if (c['friends'] != null) 'friends_count': c['friends'],
            if (c['days'] != null) 'days': c['days'],
          },
        );
    } catch (e) {
      if (mounted) setState(() => err = s.err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (u == null)
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: err != null ? Text(err!) : const BlockWait(size: 64),
        ),
      );
    final blocked = u!['blocked'] == true;
    return FriendProfileView(
      u: u!,
      style: FriendProfileStyle.visitor,
      onShare: () => showShareSheet(
        context,
        kind: 'profile',
        id: widget.userId,
        name: '${u!['name'] ?? ''}',
      ),
      appBarActions: [
        if (s.isSuperAdmin)
          IconButton(
            tooltip: s.t('adm_user_actions'),
            icon: const Icon(Icons.admin_panel_settings_rounded),
            onPressed: () async {
              final done = await showGlassSheet<bool>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AdminUserActions(
                  userId: widget.userId,
                  name: '${u!['name'] ?? ''}',
                ),
              );
              if (done == true) load();
            },
          ),
        const SizedBox(width: 6),
      ],
      onMessage: () async {
        try {
          final c = await s.api.startDm(widget.userId);
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                conv: {
                  'id': c,
                  'other_id': widget.userId,
                  'name': u!['name'],
                  'photo': u!['photo'],
                },
              ),
            ),
          );
        } catch (e) {
          if (mounted) toast(context, s.err(e), kind: ToastKind.error);
        }
      },
      onBlock: () async {
        if (!blocked &&
            !await confirmDialog(
              context,
              s,
              TP('colon_q', {'a': s.t('block'), 'b': u!['name']}),
              okLabel: s.t('block'),
            ))
          return;
        try {
          blocked
              ? await s.api.unblock(widget.userId)
              : await s.api.block(widget.userId);
          await s.refreshConvs();
          if (!mounted) return;
          toast(
            context,
            blocked ? s.t('saved') : s.t('blocked_done'),
            kind: ToastKind.done,
          );
          if (!blocked)
            Navigator.of(context).popUntil((r) => r.isFirst);
          else
            load();
        } catch (e) {
          if (mounted) toast(context, s.err(e), kind: ToastKind.error);
        }
      },
      onReport: () => reportDialog(context, s, 'user', widget.userId),
    );
  }
}

/// إجراءات سريعة للأدمن على أي حساب: زيادة أو خصم نقط، وتغيير الخطة.
/// الصلاحية بتتحاسب على السيرفر كمان، مش في الواجهة بس.
class AdminUserActions extends StatefulWidget {
  final String userId;
  final String name;
  const AdminUserActions({super.key, required this.userId, required this.name});
  @override
  State<AdminUserActions> createState() => _AdminUserActionsState();
}

class _AdminUserActionsState extends State<AdminUserActions> {
  Map<String, dynamic>? d;
  bool busy = false;
  String plan = 'free';
  final _days = TextEditingController(text: '30');

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.adminUserDetail(widget.userId);
      if (mounted)
        setState(() {
          d = r;
          plan = '${r['plan'] ?? 'free'}';
        });
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    }
  }

  Future<void> _points(bool give) async {
    final s = context.read<AppState>();
    final amount = TextEditingController();
    final reason = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: s.t(give ? 'adm_give_points' : 'adm_take_points'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(hintText: s.t('adm_points_amount')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: reason,
            maxLines: 2,
            decoration: InputDecoration(hintText: s.t('adm_points_reason')),
          ),
        ],
      ),
      okLabel: s.t('adm_apply'),
    );
    if (ok != true) return;
    final n = int.tryParse(amount.text.trim()) ?? 0;
    final why = reason.text.trim();
    if (n <= 0 || why.length < 2) {
      if (mounted)
        toast(context, s.t('adm_points_reason'), kind: ToastKind.error);
      return;
    }
    setState(() => busy = true);
    try {
      final before = (d?['points'] as num?)?.toInt() ?? 0;
      final after = await s.api.adminAdjustPoints(
        widget.userId,
        give ? n : -n,
        why,
      );
      await load();
      final now = (d?['points'] as num?)?.toInt();
      final landed = now == after && after == before + (give ? n : -n);
      if (!mounted) return;
      toast(
        context,
        s.t(landed ? 'adm_points_done' : 'adm_write_failed'),
        kind: landed ? ToastKind.done : ToastKind.error,
      );
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setPlan() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final want = plan;
      final days = int.tryParse(_days.text.trim()) ?? 30;
      final r = await s.api.adminSetPlan(widget.userId, want, days);
      await load();
      // النجاح بيتقال بس لو القراءة بعد الكتابة رجّعت نفس الخطة
      final landed = r['ok'] == true && d?['plan'] == want;
      if (!mounted) return;
      toast(
        context,
        s.t(landed ? 'adm_plan_done' : 'adm_write_failed'),
        kind: landed ? ToastKind.done : ToastKind.error,
      );
    } catch (e) {
      if (mounted) toast(context, s.err(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final points = (d?['points'] as num?)?.toInt();
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: GlassPanel(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 20,
                  color: kAmber,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('adm_user_actions'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context, busy),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              widget.name,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).hintColor,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _kv(
                    context,
                    s.t('adm_points_label'),
                    points == null ? '—' : '$points',
                  ),
                ),
                Expanded(
                  child: _kv(context, s.t('adm_plan_now'), _planLabel(s, d)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: busy ? null : () => _points(true),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(s.t('adm_give_points')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: kDanger,
                    ),
                    onPressed: busy ? null : () => _points(false),
                    icon: const Icon(Icons.remove_rounded),
                    label: Text(s.t('adm_take_points')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              s.t('adm_plan_set'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final p in ['free', 'plus', 'pro'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s.t('adm_plan_$p')),
                      selected: plan == p,
                      onSelected: (_) => setState(() => plan = p),
                    ),
                  ),
              ],
            ),
            if (plan == 'plus')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(hintText: s.t('adm_plan_days')),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: busy ? null : _setPlan,
              child: Text(s.t('adm_apply')),
            ),
          ],
        ),
      ),
    );
  }

  /// الخطة زي ما هي محفوظة، ومعاها آخر يوم لو ليها مدة.
  String _planLabel(AppState s, Map<String, dynamic>? detail) {
    final p = '${detail?['plan'] ?? 'free'}';
    final until = detail?['plan_until'];
    if (until is! String || until.isEmpty) return s.t('adm_plan_$p');
    final dt = DateTime.tryParse(until)?.toLocal();
    if (dt == null) return s.t('adm_plan_$p');
    final d = dt.toIso8601String().substring(0, 10);
    final expired = dt.isBefore(DateTime.now());
    return expired
        ? '${s.t('adm_plan_$p')} · ${s.t('adm_plan_expired')}'
        : '${s.t('adm_plan_$p')} · ${s.t('adm_plan_until')} $d';
  }

  Widget _kv(BuildContext c, String k, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(k, style: TextStyle(fontSize: 11.5, color: Theme.of(c).hintColor)),
      const SizedBox(height: 2),
      Text(
        v,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ],
  );
}
