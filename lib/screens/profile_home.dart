import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../maps_link.dart';
import '../push.dart';
import '../strings.dart';
import '../widgets.dart';
import 'image_viewer.dart';
import 'open_profile.dart';
import 'people.dart';
import 'invite.dart';
import 'profile.dart';
import 'settings_v2.dart';
import 'daira_tab.dart' show PostCard;

// ألوان شاشة «حسابي» من التصميم المعتمد.
const Color kProfBg = Color(0xFF131722);
const Color kProfCream = Color(0xFFF4EEE0);
const Color kProfDim = Color(0xFFC9CBD3);
const Color kProfGold = Color(0xFFE2A53F);

const TextStyle _nameStyle = TextStyle(
  fontFamily: kAppFont,
  fontFamilyFallback: kAppFallback,
  fontSize: 20,
  height: 24 / 20,
  fontWeight: FontWeight.w800,
  color: kProfCream,
);

const TextStyle _bodyStyle = TextStyle(
  fontFamily: kAppFont,
  fontFamilyFallback: kAppFallback,
  fontSize: 14,
  height: 20 / 14,
  color: kProfCream,
);

const TextStyle _dimStyle = TextStyle(
  fontFamily: kAppFont,
  fontFamilyFallback: kAppFallback,
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w500,
  color: kProfDim,
);

const TextStyle _btnStyle = TextStyle(
  fontFamily: kArFont,
  fontFamilyFallback: kAppFallback,
  fontSize: 14,
  fontWeight: FontWeight.w700,
);

/// زجاج التصميم: تعبئة ٧٪، حد ١٦٪، وضباب ٢٢.
Widget _glass({required Widget child, double radius = 20}) => ClipRRect(
  borderRadius: BorderRadius.circular(radius),
  child: BackdropFilter(
    filter: glassFilter(sigma: 22),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: .16)),
      ),
      child: child,
    ),
  ),
);

/// هالة دايرية زي التصميم (تتدرّج للشفاف عند ٧٠٪).
Widget _glow(Color c) => Container(
  width: 320,
  height: 320,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(
      colors: [c.withValues(alpha: .55), c.withValues(alpha: 0)],
      stops: const [0, .7],
    ),
  ),
);

/// دواير الهيدر: ٣ دوائر رفيعة حوالين (٨٠، ٦٠).
class _RingsPainter extends CustomPainter {
  const _RingsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = kProfCream.withValues(alpha: .12);
    for (final r in const [50.0, 90.0, 130.0]) {
      canvas.drawCircle(const Offset(80, 60), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter old) => false;
}

/// شاشة حسابي بالتصميم الاجتماعي: هيدر متدرّج، صورة طالعة فوقه، أرقام،
/// ٣ أزرار، تابات، وكارت المحتوى.
class ProfileHome extends StatefulWidget {
  const ProfileHome({
    super.key,
    this.push,
    this.userId,
    this.debugUser,
    this.debugStats,
    this.debugPosts,
    this.debugFriends,
  });

  /// بيانات جاهزة للرندر في الاختبارات بس.
  final Map<String, dynamic>? debugUser;
  final Map<String, dynamic>? debugStats;
  final List<Map<String, dynamic>>? debugPosts;
  final List<Map<String, dynamic>>? debugFriends;

  /// لما يبقى فيه userId، الشاشة بتعرض بروفايل شخص تاني بنفس شكل «حسابي»
  /// بالظبط، بس من غير الجير وأزرار تعديل/مشاركة/دعوة.
  final String? userId;
  final PushService? push;

  bool get isVisitor => userId != null;

  @override
  State<ProfileHome> createState() => _ProfileHomeState();
}

class _ProfileHomeState extends State<ProfileHome> {
  int tab = 0;

  /// بروفايل شخص تاني (نسخة الزائر) وأرقامه وبوستاته.
  Map<String, dynamic>? other;
  List<Map<String, dynamic>>? posts;

  /// أصحاب صاحب البروفايل — تبويب «أصحاب».
  List<Map<String, dynamic>>? friends;

  bool get visitor => widget.userId != null;

  @override
  void initState() {
    super.initState();
    if (widget.debugUser != null) {
      other = widget.debugUser;
      posts = widget.debugPosts;
      friends = widget.debugFriends;
      return;
    }
    if (widget.debugPosts != null) {
      posts = widget.debugPosts;
      friends = widget.debugFriends;
      return;
    }
    if (visitor) {
      _loadVisitor();
    } else {
      _loadPosts();
      _loadMyFriends();
    }
  }

  Future<void> _loadPosts() async {
    final s = context.read<AppState>();
    final id = '${s.me?['id'] ?? ''}';
    if (id.isEmpty) return;
    final r = await s.api.userPosts(id);
    if (mounted) setState(() => posts = r);
  }

  Future<void> _loadMyFriends() async {
    final s = context.read<AppState>();
    final id = '${s.me?['id'] ?? ''}';
    if (id.isEmpty) return;
    final r = await s.api.userFriends(id);
    if (mounted) setState(() => friends = r);
  }

  Future<void> _loadVisitor() async {
    final s = context.read<AppState>();
    final id = widget.userId!;
    try {
      final card = await s.api.userCard(id);
      final c = await s.api.userCounts(id);
      final ps = await s.api.userPosts(id);
      final fr = await s.api.userFriends(id);
      if (!mounted) return;
      setState(() {
        other = {
          ...card,
          if (c['friends'] != null) 'friends_count': c['friends'],
          if (c['days'] != null) 'days': c['days'],
        };
        posts = ps;
        friends = fr;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        other ??= {'id': id, 'name': ''};
        posts ??= const [];
      });
    }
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

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (visitor && other == null) {
      return Scaffold(
        backgroundColor: kProfBg,
        body: SafeArea(
          child: Stack(
            children: [
              const Center(child: BlockWait(size: 56)),
              PositionedDirectional(
                top: 12,
                start: 16,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.pop(context),
                  child: _glass(
                    radius: 22,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.arrow_forward_rounded, size: 22, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final me = visitor ? (other ?? const <String, dynamic>{}) : s.me!;
    final pad = MediaQuery.of(context).padding;
    final topInset = pad.top;
    final bottomInset = pad.bottom;
    final headerH = 168.0 + topInset;

    final bio = '${me['bio'] ?? ''}'.trim();
    final school = '${me['school'] ?? ''}'.trim();
    final city = '${me['city'] ?? ''}'.trim();
    final infoCount = [bio, school, city].where((x) => x.isNotEmpty).length;
    final infoH = infoCount == 0 ? 0.0 : infoCount * 20.0 + (infoCount - 1) * 8.0;

    return Scaffold(
      backgroundColor: kProfBg,
      body: LayoutBuilder(
        builder: (c, box) {
          final fixed =
              headerH + 52 + 16 + infoH + 16 + 72 + 16 + 48 + 16 + 48 + 16;
          // آخر كارت لازم يخلص فوق البار العايم بمسافة، فبنحسب الفاضي بالظبط.
          final cardH = (box.maxHeight - fixed - bottomInset - 16).clamp(
            96.0,
            340.0,
          );
          return Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: kProfBg)),
              Positioned(top: 380, left: -130, child: _glow(const Color(0xFF4655A0))),
              Positioned(bottom: -120, right: -40, child: _glow(const Color(0xFF2C7A82))),
              RefreshIndicator(
                onRefresh: s.refreshMe,
                color: kProfGold,
                backgroundColor: const Color(0xFF1B2030),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    SizedBox(
                      height: headerH + 52,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: headerH,
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(32),
                              ),
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment(-0.34, -0.94),
                                    end: Alignment(0.34, 0.94),
                                    colors: [Color(0xFF35436E), Color(0xFF1D2438)],
                                  ),
                                ),
                                child: CustomPaint(
                                  painter: const _RingsPainter(),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: topInset + 16,
                            left: 16,
                            right: 16,
                            child: Row(
                              children: [
                                Text(
                                  // «حسابي» لصاحب الحساب، وللزائر «البروفايل».
                                  visitor ? T('the_profile') : T('profile'),
                                  style: const TextStyle(
                                    fontFamily: kAppFont,
                                    fontFamilyFallback: kAppFallback,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: kProfCream,
                                    height: 1.2,
                                  ),
                                ),
                                const Spacer(),
                                // الزائر: زرار رجوع مكان الجير. صاحب الحساب: الجير.
                                if (visitor)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(22),
                                    onTap: () => Navigator.pop(context),
                                    child: _glass(
                                      radius: 22,
                                      child: const SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 22,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  InkWell(
                                    borderRadius: BorderRadius.circular(22),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SettingsV2(push: widget.push),
                                      ),
                                    ),
                                    child: _glass(
                                      radius: 22,
                                      child: const SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          Icons.settings_outlined,
                                          size: 22,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // الصورة بتطلع ٥٢ فوق الهيدر.
                          Positioned(
                            top: headerH - 52,
                            right: 16,
                            width: 104,
                            height: 104,
                            child: GestureDetector(
                              onTap: () {
                                final ph = '${me['photo'] ?? ''}';
                                if (ph.isNotEmpty) {
                                  openImageViewer(context, ph, bucket: 'avatars');
                                }
                              },
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 104,
                                    height: 104,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: kProfBg,
                                      border: Border.all(color: kProfCream, width: 3),
                                    ),
                                    child: FramedAvatar(
                                      photo: me['photo'],
                                      name: '${me['name'] ?? ''}',
                                      size: 92,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: headerH,
                            left: 16,
                            right: 16 + 104 + 12,
                            height: 52,
                            // الاسم + اليوزرنيم ممكن يزيدوا ١ بكسل مع البادج،
                            // فالـOverflowBox بيسيبهم ياخدوا ارتفاعهم الطبيعي
                            // من غير قص ومن غير ما تحرّك باقي الشاشة.
                            child: OverflowBox(
                              alignment: Alignment.bottomCenter,
                              maxHeight: 64,
                              child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: nameWithBadge(
                                        '${me['name'] ?? ''}',
                                        kind: '${me['verified_kind'] ?? ''}',
                                        style: _nameStyle,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                _username(context, s, me),
                              ],
                            ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (infoCount > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (bio.isNotEmpty)
                              Text(
                                bio,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.start,
                                style: _bodyStyle,
                              ),
                            if (bio.isNotEmpty && (school.isNotEmpty || city.isNotEmpty))
                              const SizedBox(height: 8),
                            if (school.isNotEmpty) _infoRow(Icons.school_outlined, school),
                            if (school.isNotEmpty && city.isNotEmpty)
                              const SizedBox(height: 8),
                            if (city.isNotEmpty)
                              _infoRow(
                                Icons.place_outlined,
                                city,
                                onTap: () => openInMaps(
                                  context,
                                  address: [school, city]
                                      .where((x) => x.isNotEmpty)
                                      .join(' · '),
                                ),
                              ),
                          ],
                        ),
                      ),
                    // صف المربعات (نقطة/تقييمك/ماتشات/دقيقة) اتشال خالص من
                    // «حسابي» وبروفايل الزائر.
                    if (!visitor) ...[
                      const SizedBox(height: 16),
                      _buttons(context, s),
                    ],
                    const SizedBox(height: 16),
                    _tabs(context, s),
                    const SizedBox(height: 16),
                    if (tab == 0 && (posts?.isNotEmpty ?? false))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            for (final p in posts!) ...[
                              PostCard(
                                post: p,
                                onChanged: visitor ? _loadVisitor : _loadPosts,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      )
                    else if (tab == 1 && (friends?.isNotEmpty ?? false))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            for (final f in friends!) ...[
                              _friendTile(context, f),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(height: cardH, child: _content(s)),
                      ),
                    SizedBox(height: bottomInset + 16),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _username(BuildContext c, AppState s, Map<String, dynamic> me) {
    final u = '${me['username'] ?? ''}'.trim();
    final has = u.isNotEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: visitor
          ? null
          : () async {
              if (await showUsernameDialog(c)) s.refreshMe();
            },
      child: Text(
        has ? '@$u' : s.t('set_username'),
        textDirection: has ? TextDirection.ltr : null,
        textAlign: has ? TextAlign.right : TextAlign.start,
        style: has
            ? _dimStyle
            : _dimStyle.copyWith(color: kProfGold, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, {VoidCallback? onTap}) {
    final row = Row(
      children: [
        Icon(icon, size: 18, color: kProfGold),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _dimStyle,
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return InkWell(borderRadius: BorderRadius.circular(8), onTap: onTap, child: row);
  }

  Widget _buttons(BuildContext c, AppState s) {
    Widget solid(IconData i, String label, VoidCallback tap) => SizedBox(
      height: 48,
      child: Material(
        color: kProfCream,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: tap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kProfCream),
            ),
            child: Center(child: _btnBody(i, label, kProfBg)),
          ),
        ),
      ),
    );
    Widget ghost(IconData i, String label, VoidCallback tap) => SizedBox(
      height: 48,
      child: _glass(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: tap,
          child: Center(child: _btnBody(i, label, kProfCream)),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: solid(
              Icons.edit_outlined,
              T('edit_word'),
              () => Navigator.push(
                c,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ghost(
              Icons.ios_share_rounded,
              T('share_word'),
              () => _shareProfile(c, s),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ghost(
              Icons.person_add_alt_1_rounded,
              T('invite_friends'),
              () => Navigator.push(
                c,
                MaterialPageRoute(builder: (_) => const InviteScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _btnBody(IconData icon, String label, Color color) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            style: _btnStyle.copyWith(color: color, fontSize: 13.5),
          ),
        ],
      ),
    ),
  );

  /// صف صاحب واحد: أفاتار + الاسم + @username، والضغط بيفتح بروفايله.
  Widget _friendTile(BuildContext c, Map<String, dynamic> f) {
    final name = '${f['name'] ?? ''}'.trim();
    final user = '${f['username'] ?? ''}'.trim();
    final city = '${f['city'] ?? ''}'.trim();
    return _glass(
      radius: 16,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openUserProfile(c, f['id']),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Avatar(
                photo: f['photo'] as String?,
                name: name.isEmpty ? '؟' : name,
                size: 42,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name.isEmpty ? 'بدون اسم' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: kProfCream,
                      ),
                    ),
                    if (user.isNotEmpty || city.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        user.isNotEmpty ? '@$user' : city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // الاتنين لاتيني، فالاتجاه LTR عشان @ تيجي قبل الاسم.
                        textDirection: user.isNotEmpty ? TextDirection.ltr : null,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 12,
                          color: kProfDim,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs(BuildContext c, AppState s) {
    // تبويب «ماتشات» اتشال — مكانه «أصحاب» بأصحاب صاحب البروفايل الحقيقيين.
    final labels = [s.t('posts_tab'), s.t('fp_friends'), s.t('study_tab_word')];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 48,
        child: _glass(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() => tab = i),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: tab == i
                              ? Colors.white.withValues(alpha: .16)
                              : Colors.transparent,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              style: _btnStyle.copyWith(
                                color: tab == i ? kProfCream : kProfDim,
                                fontWeight: tab == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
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

  Widget _content(AppState s) {
    if ((tab == 0 && posts == null) || (tab == 1 && friends == null)) {
      return _glass(
        child: const Center(child: BlockWait(size: 48)),
      );
    }
    final data = [
      (Icons.add_rounded, s.t('prof_no_posts'), s.t('prof_no_posts_sub')),
      (Icons.people_outline_rounded, s.t('prof_no_friends'),
          s.t(visitor ? 'prof_no_friends_sub' : 'no_friends_sub')),
      (Icons.menu_book_outlined, s.t('prof_no_study'), s.t('prof_no_study_sub')),
    ][tab];
    return _glass(
      child: LayoutBuilder(
        builder: (c, box) => Padding(
          padding: const EdgeInsets.all(14),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: math.max(40, box.maxWidth - 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kProfGold, width: 1.6),
              ),
              child: Icon(data.$1, size: 22, color: kProfGold),
            ),
            const SizedBox(height: 8),
            Text(
              data.$2,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: kProfCream,
              ),
            ),
            const SizedBox(height: 8),
                    Text(
                      data.$3,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 13,
                        color: kProfDim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
