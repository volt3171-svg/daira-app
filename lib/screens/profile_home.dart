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
import 'people.dart';
import 'invite.dart';
import 'profile.dart';
import 'settings_v2.dart';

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
  const ProfileHome({super.key, this.push});
  final PushService? push;

  @override
  State<ProfileHome> createState() => _ProfileHomeState();
}

class _ProfileHomeState extends State<ProfileHome> {
  int tab = 0;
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
      if (mounted) setState(() => mins = (h['study_today'] as num?)?.toInt() ?? 0);
    } catch (_) {}
    try {
      final b = await s.api.myBookings();
      if (mounted) {
        setState(
          () => matches = b.where((x) => '${x['status']}' != 'cancelled').length,
        );
      }
    } catch (_) {}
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
    final me = s.me!;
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
          final cardH = (box.maxHeight - fixed - bottomInset - 16).clamp(
            160.0,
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
                                  T('profile'),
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
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: kProfGold,
                                        border: Border.all(color: kProfBg, width: 3),
                                      ),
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
                                        badge: 18,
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
                    const SizedBox(height: 16),
                    _stats(context, me),
                    const SizedBox(height: 16),
                    _buttons(context, s),
                    const SizedBox(height: 16),
                    _tabs(context, s),
                    const SizedBox(height: 16),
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
      onTap: () async {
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

  Widget _stats(BuildContext c, Map<String, dynamic> me) {
    final pts = (me['points'] as num?)?.toInt() ?? 0;
    final items = <List<Object?>>[
      [qty(pts), T('point_word'), () => Navigator.push(
        c,
        MaterialPageRoute(builder: (_) => const PointsLogScreen()),
      )],
      [qty(0), T('your_rating'), null],
      [qty(matches ?? 0), T('matches'), null],
      [qty(mins ?? 0), T('minute_word'), null],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 72,
        child: _glass(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    color: Colors.white.withValues(alpha: .14),
                  ),
                Expanded(
                  child: InkWell(
                    onTap: items[i][2] as VoidCallback?,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${items[i][0]}',
                          style: const TextStyle(
                            fontFamily: kAppFont,
                            fontFamilyFallback: kAppFallback,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: kProfCream,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${items[i][1]}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: kAppFont,
                            fontFamilyFallback: kAppFallback,
                            fontSize: 12,
                            color: kProfDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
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

  Widget _btnBody(IconData icon, String label, Color color) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(label, maxLines: 1, style: _btnStyle.copyWith(color: color)),
      ],
    ),
  );

  Widget _tabs(BuildContext c, AppState s) {
    final labels = [s.t('posts_tab'), s.t('matches'), s.t('study_tab_word')];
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
    final data = [
      (Icons.add_rounded, s.t('prof_no_posts'), s.t('prof_no_posts_sub')),
      (Icons.sports_soccer_rounded, s.t('prof_no_matches'), s.t('prof_no_matches_sub')),
      (Icons.menu_book_outlined, s.t('prof_no_study'), s.t('prof_no_study_sub')),
    ][tab];
    return _glass(
      child: LayoutBuilder(
        builder: (c, box) => Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: math.max(40, box.maxWidth - 32),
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
