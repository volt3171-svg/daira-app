import 'package:permission_handler/permission_handler.dart' as ph;
import '../push.dart';
import 'push_permission.dart';
import 'web_push_tile.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import 'profile.dart';
import 'support.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../strings.dart';
import '../ink_switch.dart';
import '../moments.dart';

/// الإعدادات: الإشعارات، ساعات الهدوء، الظهور في الترتيب، اللغة، المحظورين، تواصل معنا.
class SettingsV2 extends StatelessWidget {
  SettingsV2({super.key, this.push});
  final PushService? push;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    bool on(String k) => s.me?[k] != false;

    Future<void> askForDevicePermission() async {
      final service = push;
      if (service == null || !PushService.supported || !context.mounted) return;
      final permission = await ph.Permission.notification.status;
      if (permission.isGranted || !context.mounted) return;
      final uid = s.api.uid;
      await s.prefs.setBool('daira_push_prompt_seen_$uid', true);
      if (!context.mounted ||
          await showPushPermission(context, s) != true ||
          !context.mounted)
        return;
      if (permission.isPermanentlyDenied) {
        await ph.openAppSettings();
      } else {
        await service.request();
      }
    }

    Future<void> setToggle(String key, bool enabled) async {
      if (key == 'notif_enabled' && enabled) {
        await askForDevicePermission();
      }
      await s.setSetting(key, enabled);
    }

    Widget toggle(String key, String title, String sub, {bool bell = false}) => Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      sub,
                      style: TextStyle(fontSize: 12.5, color: t.hintColor),
                    ),
                  ],
                ),
              ),
              if (bell)
                BellToggle(
                  on: on(key),
                  onTap: () => setToggle(key, !on(key)),
                )
              else
                InkSwitch(
                  scale: kInkSwitchRowScale,
                  value: on(key),
                  onChanged: (v) => setToggle(key, v),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.5)),
      ],
    );

    // صف شكل التطبيق: عرض بس — أيقونة شرارة والقيمة (زجاج). مفيش اختيارات تانية.
    Widget look() => Column(
      children: [
        InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AppearanceScreen()),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 14, 12),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: accentOn(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T('appearance'),
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        s.glass
                            ? T('glass_word')
                            : (s.appearance == 0
                                  ? T('light_word')
                                  : T('dark_strong')),
                        style: TextStyle(fontSize: 12.5, color: t.hintColor),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: t.hintColor, size: 22),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.5)),
      ],
    );

    Widget link(String title, String? value, VoidCallback tap) => Column(
      children: [
        InkWell(
          onTap: tap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              children: [
                Icon(Icons.chevron_left_rounded, color: t.hintColor, size: 22),
                Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (value != null) ...[
                      SizedBox(height: 3),
                      Text(
                        value,
                        style: TextStyle(fontSize: 12.5, color: t.hintColor),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.5)),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(T('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // في وضع الزجاج: مجموعتين كروت. في العادي: صفوف عادية زي الأول.
          GlassGroup(
            child: Column(
              children: [
                toggle('notif_enabled', T('notif_title'), T('notif_sub'), bell: true),
                if (kIsWeb) const WebPushTile(),
                if (push != null &&
                    PushService.supported &&
                    on('notif_enabled'))
                  FutureBuilder<ph.PermissionStatus>(
                    future: ph.Permission.notification.status,
                    builder: (context, snapshot) =>
                        snapshot.hasData &&
                            snapshot.data != ph.PermissionStatus.granted
                        ? ListTile(
                            title: Text(s.t('push_phone_settings')),
                            onTap: askForDevicePermission,
                            leading: const Icon(Icons.notifications_outlined),
                          )
                        : const SizedBox.shrink(),
                  ),
                toggle('quiet_hours', T('quiet_hours'), T('no_notif_night')),
                toggle('show_in_ranking', T('show_in_ranking'), T('ch_board')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassGroup(
            child: Column(
              children: [
                look(),
                link(
                  T('language'),
                  s.lang == 'en' ? 'English' : 'العربية',
                  () => s.setLang(s.lang == 'en' ? 'ar' : 'en'),
                ),
                link(
                  T('change_email'),
                  '${s.me?['email'] ?? ''}',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ChangeEmailScreen()),
                  ),
                ),
                link(
                  T('change_password'),
                  null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ChangePasswordScreen()),
                  ),
                ),
                link(
                  T('points_history'),
                  null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PointsLogScreen()),
                  ),
                ),
                link(
                  T('blocked_users_2'),
                  null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BlockedScreen()),
                  ),
                ),
                link(
                  'البلاغات',
                  'ابعت مشكلتك وهنرد عليك هنا',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SupportScreen()),
                  ),
                ),
                link(
                  T('contact_us'),
                  null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ContactScreen()),
                  ),
                ),
                link(
                  T('licenses'),
                  null,
                  () => showLicensePage(
                    context: context,
                    applicationName: 'دايرا',
                    applicationVersion: '1.0.0',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 28),
          InkWell(
            onTap: () async {
              if (await confirmDialog(
                context,
                s,
                T('logout_q'),
                okLabel: T('logout'),
              )) {
                await s.logout();
                if (context.mounted)
                  Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  T('logout'),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: kPink,
                  ),
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () async {
              if (!await confirmDialog(
                context,
                s,
                T('delete_account_q'),
                body: T('delete_account_body'),
                okLabel: T('delete_account'),
                danger: true,
              ))
                return;
              try {
                await s.deleteAccount();
                if (context.mounted)
                  Navigator.of(context).popUntil((r) => r.isFirst);
              } catch (e) {
                if (context.mounted)
                  toast(context, s.err(e), kind: ToastKind.error);
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  T('delete_account'),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: kPink,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 30),
        ],
      ),
    );
  }
}

/// بيانات التواصل في مكان واحد: أي تغيير في الإيميل أو الإنستجرام بيتم من هنا.
const kContactEmail = 'abdoahmed.vex@gmail.com';

/// يوزرنيم الإنستجرام من غير @. لو فاضي، صف الإنستجرام مش بيظهر.
const kContactInstagram = '3bdo_ahmedj';

/// لينكات التواصل: الإيميل بيفتح تطبيق البريد، والإنستجرام بيفتح البروفايل.
const kContactMailto =
    'mailto:$kContactEmail?subject=\u062F\u0627\u064A\u0631\u0629';
const kContactInstagramUrl = 'https://www.instagram.com/$kContactInstagram';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(T('contact_us'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            T('contact_intro'),
            style: TextStyle(fontSize: 14, color: t.hintColor),
          ),
          const SizedBox(height: 16),
          _ContactCard(
            icon: Icon(Icons.mail_outline_rounded, color: accentNow, size: 20),
            value: kContactEmail,
            url: kContactMailto,
          ),
          if (kContactInstagram.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ContactCard(
              icon: _InstagramGlyph(color: accentNow),
              // LRM قبل @ عشان علامة اليوزرنيم تفضل ملزوقة في أول الاسم جوه سطر عربي.
              value: '\u200E@$kContactInstagram',
              url: kContactInstagramUrl,
            ),
          ],
        ],
      ),
    );
  }
}

/// كارت وسيلة تواصل: أيقونة والقيمة، والدوس عليه بيفتح الوسيلة نفسها.
class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.value,
    required this.url,
  });
  final Widget? icon;
  final String value;
  final String url;

  Future<void> _open(BuildContext context) async {
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (ok) return;
    } catch (_) {}
    if (context.mounted)
      toast(context, T('cant_open_link'), kind: ToastKind.error);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: glassCardDecoration(context, 18),
          child: Row(
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 12)],
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                size: 20,
                color: Theme.of(context).hintColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// علامة الإنستجرام (المربع المدور والدايرا والنقطة) مرسومة بنفس مقاس ولون أيقونة الإيميل.
class _InstagramGlyph extends StatelessWidget {
  const _InstagramGlyph({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(20),
    painter: _InstagramGlyphPainter(color),
  );
}

class _InstagramGlyphPainter extends CustomPainter {
  _InstagramGlyphPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.095;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final inset = stroke / 2 + s * 0.015;
    final frame = Rect.fromLTWH(inset, inset, s - inset * 2, s - inset * 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, Radius.circular(s * 0.29)),
      line,
    );
    canvas.drawCircle(Offset(s / 2, s / 2), s * 0.205, line);
    canvas.drawCircle(
      Offset(s * 0.71, s * 0.29),
      s * 0.055,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_InstagramGlyphPainter old) => old.color != color;
}

/// شكل التطبيق: الوضع فوق (فاتح / داكن) والشكل تحته (عادي / زجاج).
/// الاتنين مستقلين: تقدر تختار داكن + زجاج، أو فاتح + عادي، وأي تركيبة بينهم.
class AppearanceScreen extends StatelessWidget {
  AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);

    Widget swatch({required int mode, required bool glass}) {
      final bg = kBgSteps[mode];
      final card = glass
          ? Colors.white.withValues(alpha: mode == 0 ? 0.75 : 0.14)
          : kCardSteps[mode];
      return Container(
        height: 54,
        width: 86,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: glass
              ? Border.all(color: Colors.white.withValues(alpha: 0.22))
              : null,
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 12,
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(4),
                border: glass
                    ? Border.all(color: Colors.white.withValues(alpha: 0.25))
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 26,
                height: 10,
                decoration: BoxDecoration(
                  color: accentOn(context),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget row({
      required Widget swatch,
      required String name,
      required String sub,
      required bool on,
      required VoidCallback tap,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                swatch,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        style: TextStyle(fontSize: 12.5, color: t.hintColor),
                      ),
                    ],
                  ),
                ),
                if (on)
                  Icon(
                    Icons.check_circle_rounded,
                    color: accentOn(context),
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: t.hintColor,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(T('appearance'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: [
          heading(T('look_mode')),
          row(
            swatch: swatch(mode: 0, glass: false),
            name: T('light_word'),
            sub: T('light_sub'),
            on: s.appearance == 0,
            tap: () => s.setAppearance(0),
          ),
          row(
            swatch: swatch(mode: 2, glass: false),
            name: T('dark_strong'),
            sub: T('darkest_sub'),
            on: s.appearance == 2,
            tap: () => s.setAppearance(2),
          ),
          const SizedBox(height: 6),
          heading(T('look_style')),
          row(
            swatch: swatch(mode: s.appearance, glass: false),
            name: T('normal_word'),
            sub: T('look_normal_sub'),
            on: !s.glass,
            tap: () => s.setGlass(false),
          ),
          row(
            swatch: swatch(mode: s.appearance, glass: true),
            name: T('glass_word'),
            sub: T('glass_hint'),
            on: s.glass,
            tap: () => s.setGlass(true),
          ),
        ],
      ),
    );
  }
}

/// تغيير كلمة السر: بنتأكد من الحالية الأول، وبعدها بنحدّثها في Supabase.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final cur = TextEditingController();
  final nw = TextEditingController();
  final cf = TextEditingController();
  bool busy = false;
  bool show = false;

  @override
  void dispose() {
    cur.dispose();
    nw.dispose();
    cf.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    final a = nw.text;
    if (a.length < 8) {
      toast(context, T('pw_min_8'));
      return;
    }
    if (a != cf.text) {
      toast(context, T('pw_mismatch'));
      return;
    }
    setState(() => busy = true);
    try {
      final email = s.api.sb.auth.currentUser?.email;
      if (email == null) throw ApiError('network');
      await s.api.sb.auth.signInWithPassword(email: email, password: cur.text);
      await s.api.sb.auth.updateUser(UserAttributes(password: a));
      if (mounted) {
        toast(context, T('pw_changed_stay'));
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) toast(context, T('current_pw_wrong'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // عين صغيرة جوه كل حقل بدل الـ checkbox: بتوري وتخفي الباسورد.
  Widget _field(TextEditingController c, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: !show,
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          tooltip: T('show_password'),
          icon: Icon(
            show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 20,
            color: Theme.of(context).hintColor,
          ),
          onPressed: () => setState(() => show = !show),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(T('change_password'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            T('change_pw_intro'),
            style: TextStyle(fontSize: 13, height: 1.5, color: t.hintColor),
          ),
          const SizedBox(height: 16),
          _field(cur, T('current_pw')),
          _field(nw, T('new_password')),
          _field(cf, T('confirm_new_pw')),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : _save,
            child: busy
                ? const BlockWait(size: 20, color: kOnWhite)
                : Text(
                    T('save_password'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// تغيير الإيميل: بيتحقق من التكرار ويحدّث auth والبروفايل على السيرفر.
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});
  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final email = TextEditingController();
  bool busy = false;
  String current = '';

  @override
  void initState() {
    super.initState();
    // الإيميل الحالي بيتعرض للقراءة بس، والجديد هو اللي بيتكتب.
    current = '${context.read<AppState>().me?['email'] ?? ''}';
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    final e = email.text.trim();
    if (e.isEmpty) return;
    setState(() => busy = true);
    try {
      await s.api.requestEmailChange(e);
      if (mounted) {
        toast(context, T('email_change_sent'), kind: ToastKind.done);
        Navigator.pop(context);
      }
    } catch (e2) {
      if (mounted) toast(context, s.err(e2), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(T('change_email'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            T('email_change_intro'),
            style: TextStyle(fontSize: 13, height: 1.6, color: t.hintColor),
          ),
          const SizedBox(height: 18),
          if (current.isNotEmpty) ...[
            TextField(
              controller: TextEditingController(text: current),
              readOnly: true,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: T('email_current')),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: T('email_new')),
          ),
          const SizedBox(height: 12),
          Text(
            T('email_change_note'),
            style: TextStyle(fontSize: 12, height: 1.6, color: t.hintColor),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: busy ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: busy
                ? const BlockWait(size: 20, color: kOnWhite)
                : Text(
                    T('save_word'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
