import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../moments.dart';
import '../strings.dart';
import '../rules_consent.dart';
import '../google_button.dart';
import '../google_finish_card.dart';

/// مكان زرار جوجل في شاشة التسجيل.
enum GoogleSlot { aboveForm, belowRules }

/// شاشة الدخول: الشعار، الاسم، حقلين، زرار مينت، ولينكات تحت.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.googleSlot = GoogleSlot.belowRules,
    this.debugRegister = false,
    this.debugError,
    this.debugErrCode,
  });

  final GoogleSlot googleSlot;
  /// للاختبارات والرندرات بس: تفتح على فورم التسجيل وانت مسجل خطأ معيّن.
  final bool debugRegister;
  final String? debugError;
  final String? debugErrCode;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  late bool register = widget.debugRegister, busy = false;

  /// دخول الشاشة: الشعار بيلف ويكبر مع نبضة نعناع وراه، وبعده الفورم كله
  /// بينزل مع بعضه من فوق مع ارتداد بسيط. حركة واحدة على ١٥٠٠ مللي.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final Animation<double> _markSpin = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.58, curve: Curves.easeOutQuart));
  late final Animation<double> _markFade = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.24, curve: Curves.easeOut));
  late final Animation<double> _pulse = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.55, curve: Curves.easeInOut));
  late final Animation<double> _formIn = CurvedAnimation(parent: _c, curve: const Interval(0.30, 1.0, curve: Curves.easeOutCubic));
  late final Animation<double> _formPop = CurvedAnimation(parent: _c, curve: const Interval(0.30, 1.0, curve: Curves.easeOutBack));
  final id = TextEditingController(), pw = TextEditingController(), name = TextEditingController(),
      invite = TextEditingController(), email = TextEditingController(), phone = TextEditingController();
  late String? error = widget.debugError;
  /// كود الخطأ الأخير (عشان نعرف نعرض «جرّب تاني» في مشاكل النت/السيرفر بس).
  late String? errCode = widget.debugErrCode;
  bool agreed = false;
  String? sentTo;

  /// إظهار كلمة السر في شاشة الدخول (العين اللي في أول الخانة).
  bool showPw = false;

  @override
  void dispose() {
    _c.dispose();
    id.dispose(); pw.dispose(); name.dispose(); invite.dispose(); email.dispose(); phone.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final s = context.read<AppState>();
    setState(() { busy = true; error = null; errCode = null; });
    try {
      if (!register) {
        await s.login(id.text.trim(), pw.text);
      } else {
        final em = email.text.trim();
        if (pw.text.length < 8) throw ApiError('weak_password');
        if (!em.contains('@') || !em.contains('.')) throw ApiError('email_required');
        if (!agreed) throw ApiError('rules_required');
        final ph = phone.text.trim();
        await s.register({'invite': invite.text.trim(), 'name': name.text.trim(), 'password': pw.text,
          'email': em, if (ph.isNotEmpty) 'phone': ph});
        if (!mounted) return;
        // تسجيل جديد: الإيميل محتاج تأكيد قبل الدخول.
        if (s.pendingConfirmEmail != null) {
          setState(() {
            busy = false;
            sentTo = s.pendingConfirmEmail;
          });
          return;
        }
      }
    } catch (e) {
      if (!mounted) return;
      final code = e is ApiError ? e.code : '';
      final low = code.toLowerCase();
      // حساب موجود بس الإيميل مش متأكد: نوديه على شاشة «ابعت اللينك تاني».
      if (low.contains('not_confirmed') || low.contains('not confirmed') || low.contains('email_not_confirmed')) {
        if (mounted) {
          setState(() {
            busy = false;
            sentTo = id.text.trim();
          });
        }
        return;
      }
      setState(() {
        errCode = code;
        error = code == 'invalid_invite' ? s.t('invite_bad')
            : code == 'email_required' ? T('email_needed')
            : s.err(e);
      });
    }
    if (mounted) setState(() => busy = false);
  }

  /// السطر اللي بيفصل بين جوجل والإيميل.
  Widget _orLine(ThemeData t) => Row(children: [
        Expanded(child: Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.45))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(T('or_word'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.hintColor)),
        ),
        Expanded(child: Divider(height: 1, color: t.dividerColor.withValues(alpha: 0.45))),
      ]);

  /// التسجيل بحساب جوجل — نافذة أصلية جوه التطبيق.
  Future<void> _google() async {
    final s = context.read<AppState>();
    setState(() { error = null; busy = true; });
    var unavailable = false;
    try {
      await s.googleSignIn(invite: invite.text.trim(), name: name.text.trim());
    } on ApiError catch (e) {
      if (e.code == 'google_unavailable') {
        unavailable = true;
      } else if (mounted && e.code != 'google_canceled') {
        setState(() => error = s.err(e));
      }
    } catch (e) {
      if (mounted) setState(() => error = s.err(e));
    }
    if (mounted) setState(() => busy = false);
    if (unavailable && mounted) _googleUnavailable(s);
  }

  /// النافذة مشتغلتش على الجهاز: رسالة بسيطة وزرار «جرّب تاني»، ومفيش متصفح.
  void _googleUnavailable(AppState s) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColorOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(T('google_unavailable_title'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Text(T('google_unavailable_body'),
            style: TextStyle(fontSize: 13.5, height: 1.6, color: Theme.of(ctx).hintColor)),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(T('cancel'), style: TextStyle(color: Theme.of(ctx).hintColor)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accentOn(context),
              foregroundColor: const Color(0xFF14171F),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _google();
            },
            child: Text(T('try_again'), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  /// كمّل حساب جوجل بالكود والاسم اللي في الخانات.
  Future<void> _finishGoogle() async {
    final s = context.read<AppState>();
    setState(() { busy = true; error = null; });
    try {
      final err = await s.completeGoogleSignup(invite.text, name.text);
      if (err != null && mounted) {
        setState(() => error = err == 'invalid_invite' ? T('invite_bad') : s.err(ApiError(err)));
      }
    } catch (e) {
      if (mounted) setState(() => error = s.err(e));
    }
    if (mounted) setState(() => busy = false);
  }

  void _forgot(AppState s) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(initial: id.text.trim())));
  }

  /// شاشة الدخول بشكل التصميم اللي اختاره: اللوجو صغير، اسم دايرا، ترحيب،
  /// الإيميل وكلمة السر، لينك النسيان تحت كلمة السر، زرار أبيض، «أو»،
  /// زرار جوجل، وفي الآخر إنشاء حساب وكود الدعوة.
  /// «بعتنالك لينك تأكيد» + زرار «ابعت تاني» وزرار «سجل دخول».
  Widget _sentScreen(AppState s, ThemeData t, String email) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DairaMark(size: 74),
                const SizedBox(height: 22),
                Text('بعتنالك لينك تأكيد على إيميلك',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: t.colorScheme.onSurface)),
                const SizedBox(height: 10),
                Text(email,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: t.hintColor)),
                const SizedBox(height: 8),
                Text('افتح اللينك عشان تفعّل حسابك، وبعدها سجّل دخول.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: t.hintColor)),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setState(() => busy = true);
                            final ok = await s.resendConfirm(email);
                            if (!mounted) return;
                            setState(() => busy = false);
                            toast(context, ok ? 'بعتناه تاني، بص على الإنبوكس (والسبام)' : 'مقدرتش أبعت، جرب تاني',
                                kind: ok ? ToastKind.done : ToastKind.error);
                          },
                    child: busy ? const BlockWait(size: 20) : const Text('ابعت اللينك تاني'),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => setState(() {
                    sentTo = null;
                    register = false;
                  }),
                  child: const Text('تم التأكيد؟ سجّل دخول'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginScreen(AppState s, ThemeData t) {
    final dark = t.brightness == Brightness.dark;
    final ink = dark ? kCream : const Color(0xFF14171F);
    final dim = t.hintColor;
    final labelInk = dark ? const Color(0xFFC9C2B4) : const Color(0xFF5A6070);

    Widget lab(String v) => Padding(
        padding: const EdgeInsets.only(bottom: 7, right: 4, left: 4),
        child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: labelInk))));

    InputDecoration dec(String hint, {Widget? icon}) => InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13.5, color: dim.withValues(alpha: .8), fontWeight: FontWeight.w400),
          filled: true,
          fillColor: cardColorOf(context),
          isDense: true,
          prefixIcon: icon == null
              ? null
              : Padding(padding: const EdgeInsetsDirectional.only(start: 14, end: 6), child: icon),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: accentOn(context).withValues(alpha: .6), width: 1.4)),
        );

    final linkStyle = TextButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, cons) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 22),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, cons.maxHeight - 26)),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // زرار اللغة زي الشاشة الحالية بالظبط، بشكل بيضاوي زي التصميم.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                decoration: BoxDecoration(
                  color: dark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.09)),
                ),
                padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.language_rounded, size: 13, color: dim),
                  const SizedBox(width: 5),
                  TextButton(
                    style: linkStyle,
                    onPressed: () => s.setLang(s.lang == 'ar' ? 'en' : 'ar'),
                    child: Text(s.lang == 'ar' ? 'English' : 'العربية',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: ink.withValues(alpha: .85))),
                  ),
                ]),
              ),
            ),

            const Spacer(flex: 3),

            // اللوجو بنفس حركة الدخول اللي اختارها: بيلف ويكبر مع نبضة وراه.
            SizedBox(
              height: 62,
              child: Center(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final glow = math.sin(_pulse.value * math.pi);
                    return SizedBox(
                      width: 62,
                      height: 62,
                      child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                        if (glow > 0)
                          OverflowBox(
                            maxWidth: 190,
                            maxHeight: 190,
                            child: IgnorePointer(
                              child: Container(
                                width: 190,
                                height: 190,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(colors: [
                                    accentOn(context).withValues(alpha: 0.22 * glow),
                                    accentOn(context).withValues(alpha: 0),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        Opacity(
                          opacity: _markFade.value,
                          child: Transform.rotate(
                            angle: (1 - _markSpin.value) * -math.pi,
                            child: Transform.scale(
                              scale: 0.55 + 0.45 * _markSpin.value,
                              child: const DairaMark(size: 62),
                            ),
                          ),
                        ),
                      ]),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 14),
            Center(
                child: Text('Daira',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: ink))),
            const SizedBox(height: 24),
            Center(
              child: Text(T('welcome_login_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: kHeadFont, fontSize: 21.5, fontWeight: FontWeight.w700, height: 1.35, color: ink)),
            ),
            const SizedBox(height: 7),
            Center(
              child: Text(T('welcome_login_sub'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.5, color: dim, fontWeight: FontWeight.w400)),
            ),

            const SizedBox(height: 26),
            lab(T('email')),
            SizedBox(
              height: 48,
              child: TextField(
                controller: id,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: dec('name@example.com', icon: Icon(Icons.mail_outline_rounded, size: 18, color: dim)),
              ),
            ),
            const SizedBox(height: 13),
            lab(T('password')),
            SizedBox(
              height: 48,
              child: TextField(
                controller: pw,
                obscureText: !showPw,
                decoration: dec('••••••••',
                    icon: GestureDetector(
                      onTap: () => setState(() => showPw = !showPw),
                      child: Icon(showPw ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 18, color: dim),
                    )),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: linkStyle,
                onPressed: () => _forgot(s),
                child: Text(T('forgot_pw_q'),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: labelInk)),
              ),
            ),

            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5, height: 1.5)),
              ),

            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: busy ? null : submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: dark ? Colors.white : null,
                  foregroundColor: dark ? const Color(0xFF141926) : null,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                child: busy
                    ? const BlockWait(size: 24, color: Color(0xFF06201B))
                    : Text(T('login_word'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              ),
            ),

            const SizedBox(height: 14),
            _orLine(t),
            const SizedBox(height: 13),

            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: busy ? null : _google,
                style: OutlinedButton.styleFrom(
                  backgroundColor: dark ? Colors.white.withValues(alpha: 0.055) : Colors.white,
                  side: BorderSide(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.10)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Image.asset('assets/google_g.png', width: 19, height: 19, filterQuality: FilterQuality.high),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(T('google_login'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
                  ),
                ]),
              ),
            ),

            const Spacer(flex: 1),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(T('no_account_q'), style: TextStyle(fontSize: 12.5, color: dim)),
              TextButton(
                style: linkStyle,
                onPressed: () => setState(() {
                  register = true;
                  error = null;
                }),
                child: Text(T('register'),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ink)),
              ),
            ]),

            if (!kConfigured)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(s.t('server_missing'),
                    textAlign: TextAlign.center, style: TextStyle(color: dim, fontSize: 11)),
              ),
          ]),
            ),
          ),
        )),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    Widget label(String v) => Padding(padding: const EdgeInsets.only(bottom: 7, right: 4, left: 4),
        child: Align(alignment: AlignmentDirectional.centerStart,
            child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.hintColor))));

    InputDecoration dec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13.5, color: t.hintColor.withValues(alpha: .75), fontWeight: FontWeight.w400),
      filled: true, fillColor: cardColorOf(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: accentOn(context).withValues(alpha: .6), width: 1.4)),
    );

    // شاشة «بعتنالك لينك التأكيد» بعد التسجيل.
    if (sentTo != null) return _sentScreen(s, t, sentTo!);

    final pending = s.googlePending;
    if (pending) {
      if (invite.text.isEmpty && s.googleInvite.isNotEmpty) invite.text = s.googleInvite;
      if (name.text.isEmpty && s.googleName.isNotEmpty) name.text = s.googleName;
    }
    final gErr = s.googleError;

    // الدخول بس هو اللي بياخد شكل التصميم الجديد؛ التسجيل وكمّل-جوجل زي ما هما.
    if (!pending && !register) return _loginScreen(s, t);

    return Scaffold(
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FadeTransition(opacity: _markFade, child: Align(alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: () => s.setLang(s.lang == 'ar' ? 'en' : 'ar'),
                child: Text(s.lang == 'ar' ? 'English' : 'العربية', style: const TextStyle(fontSize: 12.5))))),
          const SizedBox(height: 34),
          SizedBox(
            height: 90,
            child: Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final glow = math.sin(_pulse.value * math.pi);
                  return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                    if (glow > 0)
                      Positioned(left: -85, top: -85, child: IgnorePointer(child: Container(
                        width: 260, height: 260,
                        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(
                          colors: [accentOn(context).withValues(alpha: 0.30 * glow), accentOn(context).withValues(alpha: 0)])),
                      ))),
                    Opacity(
                      opacity: _markFade.value,
                      child: Transform.rotate(
                        angle: (1 - _markSpin.value) * -math.pi,
                        child: Transform.scale(scale: 0.55 + 0.45 * _markSpin.value, child: const DairaMark(size: 90)),
                      ),
                    ),
                  ]);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          FadeTransition(
            opacity: _formIn,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, -0.045), end: Offset.zero).animate(_formIn),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(_formPop),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Text(T('app_name'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.1))),
          const SizedBox(height: 8),
          Center(child: Text(T('youth_invite_only'), style: TextStyle(fontSize: 13, color: t.hintColor, fontWeight: FontWeight.w400))),
          const SizedBox(height: 36),

          if (pending) ...[
            GoogleFinishCard(
              invite: invite,
              name: name,
              busy: busy,
              error: gErr == null ? null : (gErr == 'invalid_invite' ? T('invite_bad') : s.err(ApiError(gErr))),
              onSubmit: _finishGoogle,
            ),
            const SizedBox(height: 18),
          ],

          if (!pending) ...[
          if (register && widget.googleSlot == GoogleSlot.aboveForm) ...[
            GoogleSignInButton(onPressed: busy ? null : _google),
            const SizedBox(height: 16),
            _orLine(t),
            const SizedBox(height: 20),
          ],

          if (register) ...[
            label(T('invite')),
            TextField(controller: invite, textCapitalization: TextCapitalization.characters, textDirection: TextDirection.ltr, decoration: dec(T('enter_invite_code'))),
            const SizedBox(height: 16),
            label(T('your_name')),
            TextField(controller: name, decoration: dec(T('your_name_hint'))),
            const SizedBox(height: 16),
            label(T('email')),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr, decoration: dec('name@example.com')),
            const SizedBox(height: 16),
            label(T('phone_optional')),
            TextField(controller: phone, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, decoration: dec('01xxxxxxxxx')),
            const SizedBox(height: 16),
          ] else ...[
            label(T('phone_or_email_label')),
            TextField(controller: id, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr, decoration: dec(T('enter_your_details'))),
            const SizedBox(height: 16),
          ],

          label(T('password')),
          PasswordField(controller: pw, decoration: dec('••••••••')),

          if (error != null) Padding(padding: const EdgeInsets.only(top: 14),
            child: Column(children: [
              Text(error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5, height: 1.5)),
              if (errCode == 'network' || errCode == 'no_internet' || errCode == 'server_down' || errCode == 'server_error')
                TextButton(onPressed: busy ? null : submit,
                    child: Text(T('try_again'), style: TextStyle(fontSize: 12.5, color: accentOn(context), fontWeight: FontWeight.w700))),
            ])),

          if (register) Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 14),
            child: RulesConsentCard(value: agreed, onChanged: (v) => setState(() => agreed = v)),
          ),

          if (register && widget.googleSlot == GoogleSlot.belowRules) ...[
            const SizedBox(height: 12),
            GoogleSignInButton(onPressed: busy ? null : _google),
            const SizedBox(height: 16),
            _orLine(t),
          ],

          const SizedBox(height: 22),
          SizedBox(height: 56, child: FilledButton(
            onPressed: (busy || (register && !agreed)) ? null : submit,
            child: busy ? const BlockWait(size: 24, color: Color(0xFF06201B))
                : Text(register ? T('register') : T('login_word'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          )),
          const SizedBox(height: 14),

          if (!register)
            Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
              TextButton(onPressed: () => _forgot(s),
                  child: Text(T('forgot_pw_q'), style: TextStyle(fontSize: 12.5, color: accentOn(context), fontWeight: FontWeight.w700))),
            ])
          else
            Center(child: TextButton(onPressed: () => setState(() { register = false; error = null; }),
                child: Text(T('have_account_login'), style: TextStyle(fontSize: 12.5, color: accentOn(context), fontWeight: FontWeight.w700)))),

          if (!kConfigured) Padding(padding: const EdgeInsets.only(top: 12),
            child: Text(s.t('server_missing'), textAlign: TextAlign.center, style: TextStyle(color: t.hintColor, fontSize: 11))),
          ],
                ]),
              ),
            ),
          ),
        ]),
      )),
    );
  }
}



/// شعار دايرا: حلقة كريمي مفتوحة، دايرا مينت في النص، ونقطة دهبي.
class DairaMark extends StatelessWidget {
  const DairaMark({super.key, this.size = 90});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;              // نص قطر خط الحلقة
    final dotR = size.width * 0.085;         // نص قطر النقطة الدهبي
    final dc = size.width * 0.385;             // مكان النقطة جوه الفتحة
    const half = 0.38;                        // نص فتحة الحلقة
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 4 + half, 2 * math.pi - 2 * half, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = size.width * 0.10..strokeCap = StrokeCap.round..color = kCream);
    canvas.drawCircle(c, size.width * 0.1667, Paint()..color = kSlate);
    const d = 0.7071;
    canvas.drawCircle(c + Offset(dc * d, -dc * d), dotR, Paint()..color = kPink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


/// استعادة كلمة السر: كود على الإيميل، وبعدها كلمة سر جديدة.
/// كل الخطوات على دالة password-reset، ومفيش أي كلمة سر بتتخزن هنا.
class ForgotPasswordScreen extends StatefulWidget {
  final String initial;
  /// خطوة البداية: 0 طلب الكود، 1 كتابة الكود، 2 كلمة السر الجديدة.
  /// بتتحدد من 0 في التطبيق، وبتتستخدم في اختبارات الرندر بس.
  final int initialStep;
  /// كود مبدئي في الخانات (فاضي في التطبيق، وبستخدمه في اختبارات الرندر).
  final String initialCode;
  const ForgotPasswordScreen({
    super.key,
    this.initial = '',
    this.initialStep = 0,
    this.initialCode = '',
  });
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final id = TextEditingController(text: widget.initial);
  late final code = TextEditingController(text: widget.initialCode);
  final pw = TextEditingController();
  final pw2 = TextEditingController();
  late int step = widget.initialStep;
  bool busy = false;
  String? err;
  String? token;
  bool codeErr = false;

  @override
  void dispose() {
    id.dispose();
    code.dispose();
    pw.dispose();
    pw2.dispose();
    super.dispose();
  }

  String _msg(String r) {
    final s = context.read<AppState>();
    return switch (r) {
      'no_email' => s.t('no_email'),
      'too_many_requests' => s.t('too_many_requests'),
      'too_many_attempts' => s.t('too_many_attempts'),
      'mail_not_configured' => s.t('mail_not_configured'),
      'send_failed' => s.t('send_failed'),
      'bad_code' => s.t('bad_code'),
      'expired' => s.t('expired'),
      'bad_token' => s.t('bad_token'),
      'weak_password' => s.t('weak_password'),
      'network' => s.t('network'),
      'no_internet' => s.t('no_internet'),
      'server_down' => s.t('server_down'),
      'server_error' => s.t('server_error'),
      _ => s.t('error'),
    };
  }

  Future<void> _request() async {
    final s = context.read<AppState>();
    if (id.text.trim().isEmpty) return;
    setState(() { busy = true; err = null; });
    final r = await s.api.pwReset('request', {'identifier': id.text.trim()});
    if (!mounted) return;
    setState(() {
      busy = false;
      if (r['ok'] == true) { step = 1; } else { err = _msg('${r['reason']}'); }
    });
  }

  Future<void> _verify() async {
    final s = context.read<AppState>();
    if (code.text.trim().length != 6) return;
    setState(() { busy = true; err = null; codeErr = false; });
    final r = await s.api.pwReset('verify', {'identifier': id.text.trim(), 'code': code.text.trim()});
    if (!mounted) return;
    setState(() {
      busy = false;
      final tk = '${r['token'] ?? ''}';
      if (r['ok'] == true && tk.isNotEmpty) { token = tk; step = 2; codeErr = false; }
      else { err = _msg('${r['reason']}'); codeErr = true; }
    });
  }

  Future<void> _set() async {
    final s = context.read<AppState>();
    if (pw.text.length < 8) { setState(() => err = s.t('weak_password')); return; }
    if (pw.text != pw2.text) { setState(() => err = s.t('password_mismatch')); return; }
    setState(() { busy = true; err = null; });
    final r = await s.api.pwReset('set', {'token': token, 'password': pw.text});
    if (!mounted) return;
    setState(() { busy = false; if (r['ok'] != true) err = _msg('${r['reason']}'); });
    if (r['ok'] == true) {
      toast(context, s.t('password_changed'), kind: ToastKind.done);
      Navigator.pop(context);
    }
  }

  Widget _field(TextEditingController c, String label, {bool secret = false, TextInputType? kind}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: secret
            ? PasswordField(controller: c, labelText: label)
            : TextField(
                controller: c,
                keyboardType: kind,
                decoration: InputDecoration(labelText: label),
              ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final titles = [s.t('forgot_title'), s.t('verify_code'), s.t('new_password')];
    return Scaffold(
      appBar: AppBar(title: Text(titles[step])),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Text(step == 0 ? s.t('forgot_intro') : step == 1 ? s.t('code_sent') : s.t('forgot_intro'),
            style: TextStyle(fontSize: 13.5, height: 1.6, color: t.hintColor)),
        const SizedBox(height: 18),
        if (step == 0) ...[
          _field(id, s.t('phone_or_email')),
          FilledButton(
            onPressed: busy ? null : _request,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: busy ? const BlockWait(size: 20) : Text(s.t('send_code')),
          ),
        ],
        if (step == 1) ...[
          Text(s.t('code_label'), style: TextStyle(fontSize: 13, color: t.hintColor)),
          const SizedBox(height: 10),
          CodeBoxes(
            controller: code,
            error: codeErr,
            length: 6,
            onFilled: busy ? null : _verify,
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: code,
            builder: (_, __) => FilledButton(
              onPressed: (busy || code.text.trim().length != 6) ? null : _verify,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: busy ? const BlockWait(size: 20) : Text(s.t('verify_code')),
            ),
          ),
        ],
        if (step == 2) ...[
          _field(pw, s.t('new_password'), secret: true),
          _field(pw2, s.t('repeat_password'), secret: true),
          FilledButton(
            onPressed: busy ? null : _set,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: busy ? const BlockWait(size: 20) : Text(s.t('save_password')),
          ),
        ],
        if (err != null) Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(err!, style: const TextStyle(color: kPink, fontSize: 13, height: 1.5)),
        ),
      ]),
    );
  }
}
