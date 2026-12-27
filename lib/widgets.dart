import 'dart:async';
import 'dart:async';
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:provider/provider.dart';
import 'api.dart';
import 'glass_theme.dart';
import 'strings.dart';
import 'toast_designs.dart';

/// Wraps the app so a window size change (split screen, freeform, rotation,
/// keyboard) forces a full relayout and repaint instead of leaving the old
/// surface in place. Nothing here reads a cached size.
class WindowSafe extends StatefulWidget {
  final Widget child;
  const WindowSafe({super.key, required this.child});
  @override
  State<WindowSafe> createState() => _WindowSafeState();
}

class _WindowSafeState extends State<WindowSafe> with WidgetsBindingObserver {
  double? _w, _h;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final v = View.of(context);
    final size = v.physicalSize / v.devicePixelRatio;
    if (_w == size.width && _h == size.height) return;
    _w = size.width;
    _h = size.height;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.markNeedsPaint();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

const kPrimary = Color(0xFF334155);

/// لون النص فوق الزر الأبيض في وضع الزجاج.
const kOnWhite = Color(0xFF14171F);

/// ألوان النص على الأسطح الزجاجية الشفافة (زي 177): فاتح، ومفيش مينت.
Color inkOn(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark ? kInk : kOnWhite;
Color softInkOn(BuildContext c) => const Color(0xFF9AA3AE);
Color accentOn(BuildContext c) => !gGlass.value
    ? kSlateText
    : (Theme.of(c).brightness == Brightness.dark ? Colors.white : kPrimary);

/// لون المحتوى فوق كارت زجاج: أبيض في الغامق، غامق في الفاتح.
Color onGlass(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark ? Colors.white : kPrimary;

/// نفس اللون المميز من غير context، للمكان اللي مفيهوش build context.
Color get accentNow => gGlass.value ? Colors.white : kSlateText;

/// ستايل زر الإجراء الأساسي الكبير.
/// وضع الزجاج: أبيض بنص غامق وحد واضح. الوضع العادي: نفس اللون القديم بالظبط.
ButtonStyle primaryButtonStyle({
  Color bg = kSlate,
  Color fg = kInk,
  BorderRadius? radius,
  EdgeInsetsGeometry? padding,
  Color? disabledBg,
  Color? disabledFg,
}) {
  final glass = gGlass.value;
  return ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith((st) {
      if (st.contains(WidgetState.disabled)) {
        if (disabledBg != null) return disabledBg;
        return glass ? Colors.white.withValues(alpha: 0.07) : null;
      }
      return glass ? Colors.white : bg;
    }),
    foregroundColor: WidgetStateProperty.resolveWith((st) {
      if (st.contains(WidgetState.disabled)) {
        if (disabledFg != null) return disabledFg;
        return glass ? const Color(0xFF8A93A6) : null;
      }
      return glass ? kOnWhite : fg;
    }),
    elevation: const WidgetStatePropertyAll(0),
    padding: padding == null ? null : WidgetStatePropertyAll(padding),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: radius ?? BorderRadius.circular(14),
        side: glass
            ? const BorderSide(color: Color(0xFFCDD3DB), width: 1)
            : BorderSide.none,
      ),
    ),
  );
}

/// لون أزرار الأيقونات زي المرجع اللي بعته: أخضر فاتح وأيقونة غامقة.
/// خط النص العادي في التطبيق كله. لاتيني أولًا (Plus Jakarta Sans)
/// والعربي بيرجع لـ Tajawal لأنه مفيش فيه حروف عربية.
const String kAppFont = 'Plus Jakarta Sans';

/// خط العربي الأساسي، بيستخدم كـ fallback للنص العربي.
const String kArFont = 'Tajawal';
const List<String> kAppFallback = <String>['Tajawal', 'Noto Sans Arabic'];

/// خط العناوين: أسماء الشاشات، عناوين الأقسام، الأرقام الكبيرة، واسم التطبيق.
const String kHeadFont = 'Changa';
const kFabGreen = Color(0xFFE9EDF3);
const kFabInk = Color(0xFF0C1512);
const kSlate = Color(0xFF64748B);
const kPink = Color(0xFFE0A63C);
const kDanger = Color(0xFFE5484D);
const kInk = Color(0xFFF4FBF7);

/// شكل أيقونة المساعد بره الشات: 1 مربعات، 2 جيلي.
const int kAssistantAvatar = 2;
const kCream = Color(0xFFF5EFE2);
const kAmber = Color(0xFF9DB4D9);
const kPaidGold = Color(0xFFE3B872);

/// لون مربع المساعد اللي اتختار (٢): زمردي أغمق شوية.
const kAssistantCube = Color(0xFF4353C9);

/// شكل زر المساعد دلوقتي. غيّر السطر ده لوحده لو عايز ترجّع مكعب الجلي الأخضر.
const JellyLook kJellyLook = JellyLook.dark;

enum JellyLook { dark, green }

const kSlateText = Color(0xFF64748B);
const kCardDark = Color(0xFF1B2030);
const kBgDark = Color(0xFF0E1119);
const kBgSteps = [Color(0xFFF7F4EC), Color(0xFF0E1119), Color(0xFF06080D)];
const kCardSteps = [Color(0xFFFFFFFF), Color(0xFF1B2030), Color(0xFF12151E)];

/// لون سطح الشيت زي ما شيتات التطبيق بترسمه فعلًا (مقاس بالبكسل من الشيتات
/// القديمة: ٦٨٥ في الغامق و٢٤٧٢٤٤٢٣٦ في الفاتح). الشيتات القديمة بتترسم
/// زجاج شفاف فوق الخلفية، فده اللون النهائي اللي بيوصل للعين.
const kSheetSurfaceDark = Color(0xFF06080D);
const kSheetSurfaceLight = Color(0xFFF7F4EC);

Color sheetSurfaceOf(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark ? kSheetSurfaceDark : kSheetSurfaceLight;

/// لون الكروت في الثيم الحالي.
Color cardColorOf(BuildContext c) => gGlass.value
    ? Colors.white.withValues(alpha: GlassStyle.fill)
    : (Theme.of(c).brightness == Brightness.dark ? kCardDark : Colors.white);

/// كل صفحة بتترسم فوق خلفية التطبيق، ونفس حركة الانتقال الأصلية من غير أي تغيير.
/// انتقال الصفحات في التطبيق كله:
/// العنصر المشترك (Hero) بيطير لوحده، والباقي انزلاق خفيف + تلاشي بنفس التوقيت،
/// والصفحة اللي تحت بتفضل ثابتة (مفيش حركة على البار السفلي ولا على اللي ورا).
class _BgTransition extends PageTransitionsBuilder {
  final PageTransitionsBuilder base;
  const _BgTransition(this.base);

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AppBackground(
      soften: route.isFirst ? 0 : kBgSoften,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(rtl ? -0.05 : 0.05, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      ),
    );
  }
}

PageTransitionsTheme _bgTransitions() {
  final d = const PageTransitionsTheme().builders;
  return PageTransitionsTheme(
    builders: {for (final e in d.entries) e.key: _BgTransition(e.value)},
  );
}

ThemeData buildTheme(Brightness b, {int step = 2}) {
  final dark = b == Brightness.dark;
  final light = !dark;
  final i = step < 0 ? 0 : (step > 2 ? 2 : step);
  final bg = dark ? kBgSteps[i] : kBgSteps[0];
  final card = dark ? kCardSteps[i] : kCardSteps[0];
  // وضع الزجاج: مفيش مينت خالص، الأكسنت أبيض أو رمادي هادي.
  final scheme = ColorScheme.fromSeed(seedColor: kPrimary, brightness: b)
      .copyWith(
        primary: gGlass.value ? Colors.white : kPrimary,
        onPrimary: gGlass.value ? const Color(0xFF14171F) : kInk,
        secondary: gGlass.value ? Colors.white : kSlateText,
        secondaryContainer: gGlass.value
            ? Colors.white.withValues(alpha: 0.16)
            : kPrimary,
        onSecondaryContainer: gGlass.value ? Colors.white : kInk,
        surface: bg,
        onSurface: dark ? kCream : const Color(0xFF14171F),
      );
  final t = ThemeData(
    useMaterial3: true,
    fontFamily: kAppFont,
    fontFamilyFallback: kAppFallback,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: _bgTransitions(),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w800,
        color: dark ? kCream : const Color(0xFF14171F),
      ),
    ),
    cardTheme: CardThemeData(
      color: gGlass.value
          ? Colors.white.withValues(alpha: light ? 0.86 : GlassStyle.fill)
          : card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: gGlass.value
            ? BorderSide(
                color: (light ? Colors.black : Colors.white).withValues(
                  alpha: light ? 0.07 : 0.14,
                ),
                width: 1,
              )
            : BorderSide.none,
      ),
    ),
    // في وضع الزجاج: الشرائح والحوارات والشيتس كلها نفس عيلة الزجاج
    chipTheme: ChipThemeData(
      backgroundColor: gGlass.value
          ? Colors.white.withValues(alpha: light ? 0.80 : GlassStyle.fillLite)
          : card,
      selectedColor: kPrimary,
      side: gGlass.value
          ? BorderSide(
              color: (light ? Colors.black : Colors.white).withValues(
                alpha: light ? 0.07 : 0.14,
              ),
            )
          : BorderSide.none,
      shape: const StadiumBorder(),
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: gGlass.value ? Colors.transparent : card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: gGlass.value
            ? BorderSide(
                color: (light ? Colors.black : Colors.white).withValues(
                  alpha: light ? 0.07 : 0.14,
                ),
              )
            : BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: gGlass.value ? Colors.transparent : card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        side: gGlass.value
            ? BorderSide(
                color: (light ? Colors.black : Colors.white).withValues(
                  alpha: light ? 0.07 : 0.14,
                ),
              )
            : BorderSide.none,
      ),
    ),
    // ستايل واحد لكل حقول الكتابة في التطبيق: حواف مدورة، تعبئة ناعمة، ومفيش
    // إطار أبيض صارخ. وقت التركيز بيظهر إطار رفيع مينت بنفس السماكة فمفيش قفزة.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: gGlass.value
          ? Colors.white.withValues(alpha: 0.07)
          : (dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7)),
      hintStyle: TextStyle(
        color: dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280),
        fontSize: 14,
      ),
      labelStyle: TextStyle(
        color: dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280),
        fontSize: 13.5,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: gGlass.value
            ? BorderSide(
                color: (dark ? Colors.white : Colors.black).withValues(
                  alpha: dark ? 0.14 : 0.07,
                ),
                width: 1,
              )
            : BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: gGlass.value
            ? BorderSide(
                color: (dark ? Colors.white : Colors.black).withValues(
                  alpha: dark ? 0.14 : 0.07,
                ),
                width: 1,
              )
            : BorderSide.none,
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide(
          color: kSlateText.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: kPink, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: kPink, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      // اللابل بيفضل مكانه: مفيش لابل بيطير لفوق وقت الكتابة
      floatingLabelBehavior: FloatingLabelBehavior.never,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: gGlass.value ? Colors.white : kPrimary,
        foregroundColor: gGlass.value ? kOnWhite : kInk,
        side: gGlass.value
            ? const BorderSide(color: Color(0xFFCDD3DB))
            : BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: gGlass.value ? Colors.white : kPrimary,
        foregroundColor: gGlass.value ? kOnWhite : kInk,
        side: gGlass.value
            ? const BorderSide(color: Color(0xFFCDD3DB))
            : BorderSide.none,
        elevation: 0,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF14161F) : Colors.white,
      indicatorColor: kPrimary,
      height: 68,
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (st) => IconThemeData(
          size: 22,
          color: st.contains(WidgetState.selected)
              ? kInk
              : (dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280)),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (st) => TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: st.contains(WidgetState.selected)
              ? kSlateText
              : (dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280)),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: kPrimary,
      foregroundColor: kInk,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dividerColor: dark ? const Color(0xFF272B39) : const Color(0xFFE6E4F0),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF232733) : const Color(0xFF2A2E38),
      contentTextStyle: const TextStyle(
        color: Color(0xFFE9ECF3),
        fontSize: 13,
        height: 1.3,
        fontFamily: kAppFont,
        fontFamilyFallback: kAppFallback,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
  // خطين بس: تجوال للنص، وتشانجا للعناوين. الثيم بيوزعهم على الأنماط
  // فمفيش شاشة هتخلطهم بالغلط.
  final body = t.textTheme.apply(
    fontFamily: kAppFont,
    fontFamilyFallback: kAppFallback,
  );
  final head = t.textTheme.apply(
    fontFamily: kHeadFont,
    fontFamilyFallback: kAppFallback,
  );
  return t.copyWith(
    textTheme: body.copyWith(
      displayLarge: head.displayLarge,
      displayMedium: head.displayMedium,
      displaySmall: head.displaySmall,
      headlineLarge: head.headlineLarge,
      headlineMedium: head.headlineMedium,
      headlineSmall: head.headlineSmall,
      titleLarge: head.titleLarge,
      titleMedium: head.titleMedium,
    ),
    appBarTheme: t.appBarTheme.copyWith(
      titleTextStyle: t.appBarTheme.titleTextStyle?.copyWith(
        fontFamily: kHeadFont,
        fontFamilyFallback: const ['Tajawal'],
      ),
    ),
    primaryTextTheme: t.primaryTextTheme.apply(
      fontFamily: kAppFont,
      fontFamilyFallback: kAppFallback,
    ),
  );
}

/// إطارات صورة البروفايل: نفس الكتالوج اللي على السيرفر (public.cosmetic_frames)،
/// والسيرفر هو اللي بيقول مين يقدر يلبس إيه. ده بس رسم.
class FrameStyle {
  final Color a, b;
  final bool crown;
  const FrameStyle(this.a, this.b, {this.crown = false});
}

const kFrames = <String, FrameStyle>{
  'mint': FrameStyle(Color(0xFF64748B), Color(0xFF94A3B8)),
  'gold': FrameStyle(Color(0xFFE0A63C), Color(0xFFF2CE84)),
  'ink': FrameStyle(Color(0xFFF4FBF7), Color(0xFF9DB4D9)),
  'owner': FrameStyle(Color(0xFF64748B), Color(0xFFE0A63C), crown: true),
};

/// حلقة الإطار حوالين الصورة، بسُمك بيكبر مع الحجم.
class _FrameRingPainter extends CustomPainter {
  final FrameStyle f;
  final double stroke;
  _FrameRingPainter(this.f, this.stroke);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        colors: [f.a, f.b, f.a],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(r);
    canvas.drawArc(r, 0, 2 * math.pi, false, p);
  }

  @override
  bool shouldRepaint(covariant _FrameRingPainter o) =>
      o.f != f || o.stroke != stroke;
}

/// غلاف الإطار: بيوسّع الصورة شوية ويرسم الحلقة حواليها من غير ما يقصها.
class FramedAvatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;
  final String? frame;

  /// لما يبقى فيه onTap، الصورة تبقى قابلة للضغط (بتفتح بروفايل صاحبها).
  final VoidCallback? onTap;
  const FramedAvatar({
    super.key,
    this.photo,
    required this.name,
    this.size = 48,
    this.frame,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final st = frame == null ? null : kFrames[frame!];
    if (st == null) return Avatar(photo: photo, name: name, size: size, onTap: onTap);
    if (onTap != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _framed(st),
      );
    }
    return _framed(st);
  }

  Widget _framed(FrameStyle st) {
    final stroke = math.max(2.0, size * 0.055);
    final gap = math.max(1.5, size * 0.02);
    final box = size + 2 * (stroke + gap);
    return SizedBox(
      width: box,
      height: box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _FrameRingPainter(st, stroke)),
          ),
          Avatar(photo: photo, name: name, size: size),
          if (st.crown)
            Positioned(
              top: -stroke * 0.6,
              right: stroke * 0.2,
              child: Container(
                padding: EdgeInsets.all(math.max(1.5, size * 0.02)),
                decoration: BoxDecoration(color: st.b, shape: BoxShape.circle),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  size: math.max(9, size * 0.22),
                  color: const Color(0xFF0B1410),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// زر أيقونة بشكل مربع بحواف مدوّرة: زجاج في وضع الزجاج، ولون صريح في العادي.
/// ده الزر الموحّد لأي زر أيقونة في التطبيق بدل الأخضر المصمت.
/// سطح الزر في وضع الزجاج: بلور حقيقي للي وراه، طبقة فاتحة شفافة بلمسة خضراء،
/// وحد شعري فاتح من فوق. مفيش أي تعبئة مصمتة.
Widget _glassButtonFace(BorderRadius shape, Widget child) {
  return Stack(
    children: [
      Positioned.fill(
        child: ClipRRect(
          borderRadius: shape,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ضباب فاتح: الطبقة الأساسية
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.40),
                  ),
                ),
                // لمسة خضراء خفيفة
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: kFabGreen.withValues(alpha: 0.12),
                  ),
                ),
                // لمعة من فوق
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.18),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.42),
              width: 1,
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

Widget _glassButtonShadow(BorderRadius shape, Widget child) => DecoratedBox(
  decoration: BoxDecoration(
    borderRadius: shape,
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.30),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  ),
  child: child,
);

class GlassSquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double radius;
  final double iconSize;
  final String? tooltip;
  const GlassSquareButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 58,
    this.radius = 18,
    this.iconSize = 24,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        final shape = BorderRadius.circular(radius);
        final icon = Center(
          child: Icon(this.icon, size: iconSize, color: kFabInk),
        );
        final ink = Material(
          color: Colors.transparent,
          child: InkWell(borderRadius: shape, onTap: onTap, child: icon),
        );
        return Tooltip(
          message: tooltip ?? '',
          child: SizedBox(
            width: size,
            height: size,
            child: glass
                ? _glassButtonShadow(shape, _glassButtonFace(shape, ink))
                : Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(
                        color: kFabGreen,
                        borderRadius: shape,
                      ),
                      child: ink,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

/// نفس الفكرة لزر واسع فيه أيقونة وكلام (بدل الـFAB الممتد المصمت).
class GlassPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const GlassPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        final shape = BorderRadius.circular(18);
        final row = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: kFabInk),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: kFabInk,
                ),
              ),
            ],
          ),
        );
        final ink = Material(
          color: Colors.transparent,
          child: InkWell(borderRadius: shape, onTap: onTap, child: row),
        );
        return glass
            ? _glassButtonShadow(shape, _glassButtonFace(shape, ink))
            : Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    color: kFabGreen,
                    borderRadius: shape,
                  ),
                  child: ink,
                ),
              );
      },
    );
  }
}

/// زر أيقونة دايرا (زي زر الإرسال). في الوضع العادي لون مصمت، وفي وضع الزجاج
/// سطح زجاجي شفاف بحد فاتح والأيقونة غامقة.
/// زرار الإرسال: الطيارة بتطير وتختفي وبعد ١.٦ ثانية ترجع. مفيش أي كلام على الزرار،
/// الحركة نفسها هي اللي بتقول إن الرسالة اتبعتت.
/// الإيموجي المسموح للرياكشن على الرسايل (نفس القايمة في الداتابيز).
const List<String> kRxEmojis = ['❤', '😂', '👍', '😮', '😢', '🔥'];

/// شيب صغير على كورنر الفقاعة: الإيموجي والعدد. بيدوس عليه يقلب رياكشن المستخدم.
class RxChip extends StatelessWidget {
  final String emoji;
  final int count;
  final bool mine;
  final VoidCallback onTap;
  const RxChip({
    super.key,
    required this.emoji,
    required this.count,
    required this.onTap,
    this.mine = false,
  });
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: mine
              ? kPrimary.withValues(alpha: 0.22)
              : const Color(0xFF1F2330).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: mine
                ? kPrimary.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 10.5, height: 1)),
            if (count > 1) ...[
              const SizedBox(width: 3),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: mine ? kPrimary : Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PlaneSendButton extends StatefulWidget {
  final VoidCallback? onSend;
  final bool active;
  final Color? inactiveColor;
  final Color? activeColor;
  final double size;
  final double iconSize;
  const PlaneSendButton({
    super.key,
    required this.onSend,
    this.active = true,
    this.inactiveColor,
    this.activeColor,
    this.size = 44,
    this.iconSize = 20,
  });
  @override
  State<PlaneSendButton> createState() => _PlaneSendButtonState();
}

class _PlaneSendButtonState extends State<PlaneSendButton>
    with SingleTickerProviderStateMixin {
  // ٥٦٠ طلوع + ١٠٤٠ سكون + ٤٨٠ رجوع
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2080),
  );
  // خروج سلس: بيبدأ سريع شوية وبعدين بيكمّل، عشان الطيارة تبان وهي طالعة
  // بره الزرار مش تنط بره في آخر لحظة.
  static const _out = Cubic(.5, 0, .75, 0);
  static const _in = Cubic(.2, .8, .3, 1.15);
  bool _flying = false;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  static double _kf(double p, List<double> vals, [List<double>? offs]) {
    final o =
        offs ??
        List<double>.generate(vals.length, (i) => i / (vals.length - 1));
    if (p <= o.first) return vals.first;
    if (p >= o.last) return vals.last;
    for (var i = 0; i < o.length - 1; i++) {
      if (p >= o[i] && p <= o[i + 1]) {
        final f = (p - o[i]) / (o[i + 1] - o[i]);
        return vals[i] + (vals[i + 1] - vals[i]) * f;
      }
    }
    return vals.last;
  }

  void _tap() {
    if (_flying || widget.onSend == null) return;
    widget.onSend!.call();
    setState(() => _flying = true);
    c.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _flying = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (ctx, glass, _) {
        final on = widget.active || _flying;
        final dim =
            widget.inactiveColor ?? Colors.white.withValues(alpha: 0.08);
        final ink = on
            ? (widget.activeColor != null ? kFabInk : (glass ? kFabInk : kInk))
            : Theme.of(context).hintColor;
        const shape = CircleBorder();
        // الطيارة لازم تطلع بره دايرا الزرار، فالقص على الخلفية بس.
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Material(
                  color: on ? (widget.activeColor ?? kPrimary) : dim,
                  shape: shape,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: shape,
                    onTap: on ? _tap : null,
                    child: const SizedBox(),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedBuilder(
                      animation: c,
                      builder: (_, __) => _plane(ink),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _plane(Color ink) {
    final t = (c.value * 2080).round();
    double tx = 0, ty = 0, rot = 0, sc = 1, op = 1;
    if (t < 560) {
      final p = _out.transform((t / 560).clamp(0.0, 1.0));
      // في اتجاهها هي (سهم الطيارة): تطلع فوق-يمين وتخرج بره الزرار،
      // والفيد يبدأ بدري عشان تختفي بالتدريج وهي طالعة مش جوه الدايرا.
      // قيم المرجع حرفيًا: ٢٠٪ عند (-4، 3) بدوران ٨°، و١٠٠٪ عند (70، -46)
      // بدوران -14° وscale .5 واختفاء كامل.
      const offs = [0.0, .2, 1.0];
      tx = _kf(p, const [0, -4, 70], offs);
      ty = _kf(p, const [0, 3, -46], offs);
      rot = _kf(p, const [0, 8, -14], offs) * math.pi / 180;
      sc = _kf(p, const [1, 1, .5], offs);
      op = _kf(p, const [1, 1, 0], offs);
    } else if (t > 1600) {
      final p = _in.transform(((t - 1600) / 480).clamp(0.0, 1.0));
      tx = _kf(p, const [-60, 0]);
      ty = _kf(p, const [18, 0]);
      rot = _kf(p, const [10, 0]) * math.pi / 180;
      sc = _kf(p, const [.6, 1]);
      op = _kf(p, const [0, 1]);
    } else {
      op = 0;
    }
    return Opacity(
      opacity: op.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(tx, ty),
        child: Transform.rotate(
          angle: rot,
          child: Transform.scale(
            scale: sc,
            child: Icon(
              Icons.send_rounded,
              size: widget.iconSize,
              color: ink,
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
      ),
    );
  }
}

class GlassCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final bool active;
  final Color? inactiveColor;

  /// لون اللمسة في وضع الزجاج (زي أحمر لزر الخروج). لو فاضي بيستخدم لون التطبيق.
  final Color? glassTint;
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.active = true,
    this.inactiveColor,
    this.glassTint,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        const shape = CircleBorder();
        final dim = inactiveColor ?? Colors.white.withValues(alpha: 0.08);
        final ink = active
            ? (glass ? kFabInk : kInk)
            : Theme.of(context).hintColor;
        final child = Icon(
          icon,
          size: iconSize,
          textDirection: TextDirection.ltr,
          color: ink,
        );
        final inkWell = InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Center(child: child),
        );
        if (!glass || (!active && glassTint == null)) {
          return SizedBox(
            width: size,
            height: size,
            child: Material(
              color: active ? kPrimary : dim,
              shape: shape,
              child: inkWell,
            ),
          );
        }
        return SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.40),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: (glassTint ?? kPrimary).withValues(
                          alpha: glassTint == null ? 0.12 : 0.30,
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.18),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.42),
                          width: 1,
                        ),
                      ),
                    ),
                    Material(color: Colors.transparent, child: inkWell),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// كود الستيكر -> مسار الصورة جوه التطبيق. الصور نفسها جزء من التطبيق مش من الشبكة.
String stickerAsset(String code) {
  final n = code.split('_').last;
  return 'assets/stickers/$n.png';
}

/// شارة الخطة جنب الاسم في الشات: بلس أو برو. الفري من غير شارة.
class PlanBadge extends StatelessWidget {
  final String plan;
  final double size;
  const PlanBadge({super.key, required this.plan, this.size = 1.0});
  @override
  Widget build(BuildContext context) {
    final p = plan == 'pro' ? 'pro' : (plan == 'plus' ? 'plus' : '');
    if (p.isEmpty) return const SizedBox.shrink();
    final c = p == 'pro' ? const Color(0xFFE0A63C) : kSlateText;
    final label = p == 'pro' ? T('badge_pro') : T('badge_plus');
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 5),
      padding: EdgeInsets.symmetric(horizontal: 6 * size, vertical: 1.5 * size),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5 * size,
          height: 1.25,
          fontWeight: FontWeight.w800,
          color: c,
        ),
      ),
    );
  }
}

/// شارة التوثيق: نجمة-سيل فيها علامة صح. دهبي #E9A93B للمالك، أزرق #3B82F6 للموثق،
/// من غير أي توهج أو هالة حواليها.
String verifiedKindOf(dynamic p) {
  if (p is! Map) return '';
  final k = '${p['verified_kind'] ?? ''}'.trim().toLowerCase();
  if (k == 'owner' || k == 'verified') return k;
  final v = p['verified'];
  if (v == true || v == 'true' || v == 1) return 'verified';
  return '';
}

/// اسم وتحته/جنبه شارة التوثيق لو الحساب موثّق.
Widget nameWithBadge(
  String name, {
  TextStyle? style,
  String kind = '',
  int maxLines = 1,
  TextAlign? align,
}) => _NameWithBadge(
  name: name,
  style: style,
  kind: kind,
  maxLines: maxLines,
  align: align,
);

class _NameWithBadge extends StatelessWidget {
  final String name;
  final TextStyle? style;
  final String kind;
  final int maxLines;
  final TextAlign? align;
  const _NameWithBadge({
    required this.name,
    this.style,
    this.kind = '',
    this.maxLines = 1,
    this.align,
  });

  @override
  Widget build(BuildContext context) {
    final base = style ?? const TextStyle(fontSize: 15);
    // ارتفاع سطر ثابت للاتنين عربي وإنجليزي، فمحاذاة المركز تطلع من الـlayout
    // نفسه من غير أي إزاحة محسوبة.
    final st = base.height == null ? base.copyWith(height: 1.4) : base;
    final fs = st.fontSize ?? 15;
    final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(name);
    return Row(
      mainAxisSize: MainAxisSize.min,
      // صف RTL دايماً: الاسم يمين والعلامة على شماله في اللغتين.
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            name,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
            style: st,
          ),
        ),
        const SizedBox(width: 6),
        VerifiedBadge(kind: kind, size: fs, pad: 0),
      ],
    );
  }
}

/// لون علامة التوثيق الموحّد.
const Color kSealGold = Color(0xFFE2A53F);

/// بادج العدّاد الموحّد: أحمر مصمت، رقم عربي أبيض، من غير أي توهج.
/// كل عدّاد في التطبيق (شات، تاب بار، إشعارات، جروبات) بيستخدم ده.
const Color kCountRed = Color(0xFFE2445C);

/// أزرق التطبيق: نفس أزرق دايرا الحرف الافتراضية في الأفاتار.
const Color kBrandBlue = Color(0xFF3B82F6);

class CountBadge extends StatelessWidget {
  final int count;
  final double height;
  const CountBadge({super.key, required this.count, this.height = 18});
  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      height: height,
      constraints: BoxConstraints(minWidth: height),
      padding: EdgeInsets.symmetric(horizontal: height * 0.22),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kCountRed,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: Text(
        count > 99 ? '٩٩+' : arNum(count),
        style: TextStyle(
          fontSize: height * 0.60,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.1,
        ),
      ),
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  final String kind;
  final double size;

  /// المسافة قبل الشارة. صفر لما الشارة تتشال جنب الاسم بمسافة محسوبة من برّه.
  final double pad;
  const VerifiedBadge({
    super.key,
    required this.kind,
    this.size = 15,
    this.pad = 4,
  });
  @override
  Widget build(BuildContext context) {
    final k = kind.trim().toLowerCase();
    if (k != 'owner' && k != 'verified') return const SizedBox.shrink();
    // ذهبي للمالك، أزرق للموثّق — نفس اللون في كل الشاشات.
    final c = k == 'owner' ? kSealGold : kSlate;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: pad),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _SealPainter(c)),
      ),
    );
  }
}

/// يرسم السيل: نجمة بعشرة أطراف مدببة، حد خارجي رفيع غامق، وحفرة خفيفة من فوق.
/// مفيش أي توهج برّه الشكل.
class _SealPainter extends CustomPainter {
  final Color color;
  _SealPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cx = w / 2, cy = h / 2;
    const pts = 10;
    final rOut = w * 0.47, rIn = w * 0.385;
    final shape = Path();
    for (var i = 0; i < pts * 2; i++) {
      final r = i.isEven ? rOut : rIn;
      final a = -math.pi / 2 + i * math.pi / pts;
      final x = cx + r * math.cos(a), y = cy + r * math.sin(a);
      if (i == 0) {
        shape.moveTo(x, y);
      } else {
        shape.lineTo(x, y);
      }
    }
    shape.close();
    // التعبئة
    canvas.drawPath(
      shape,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
    // علامة الصح: تخينة وواسعة على عرض النجمة، بزوايا حادة ولون غامق.
    final check = Path()
      ..moveTo(w * 0.32, h * 0.50)
      ..lineTo(w * 0.44, h * 0.63)
      ..lineTo(w * 0.68, h * 0.38);
    canvas.drawPath(
      check,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.105
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _SealPainter old) => old.color != color;
}

class Avatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;

  /// لما يبقى فيه onTap، الصورة تبقى قابلة للضغط (بتفتح بروفايل صاحبها).
  final VoidCallback? onTap;
  const Avatar({
    super.key,
    this.photo,
    required this.name,
    this.size = 48,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pic = _pic(context);
    if (onTap == null) return pic;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: pic,
    );
  }

  Widget _pic(BuildContext context) {
    final s = context.read<AppState>();
    // مفيش صور: دايرة بهوية التطبيق (ذهبي على غامق) — مفيش ألوان بنفسجي/أزرق/أحمر.
    const gold = Color(0xFFE0A63C);
    const dark = Color(0xFF1B2130);
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [gold.withValues(alpha: .30), dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: gold.withValues(alpha: .55), width: 1),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: gold,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          fontFamily: kAppFont,
          fontFamilyFallback: kAppFallback,
        ),
      ),
    );
    if (photo == null) return fallback;
    return ClipOval(
      child: SignedImage(
        bucket: 'avatars',
        path: photo!,
        width: size,
        height: size,
        cacheWidth: (size * 3).toInt(),
        fallback: fallback,
      ),
    );
  }
}

void toast(BuildContext c, String m, {ToastKind kind = ToastKind.info}) =>
    showToast(c, m, kind: kind);

/// الساعة 12/12 في كل التطبيق. بالعربي ص/م، وبالإنجليزي AM/PM.
String hm12(int hour, int minute, {bool arabicDigits = false}) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  final ap = hour < 12 ? T('am') : T('pm');
  return arabicDigits ? '${arNum(h)}:${arNum(mm)}\u00A0$ap' : '$h:$mm\u00A0$ap';
}

/// أي وقت جاي من السيرفر أو من عمود وقت: ISO أو HH:mm:ss، ويرجع بساعة 12.
/// حقل وقت بشكل 12 ساعة: بيعرض «6:00 م» وبيفتح اختيار ساعة ودقيقة ص/م.
/// خانة كلمة سر: زرار مسح (×) لما يكون فيها كلام + زرار إظهار/إخفاء.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.decoration,
    this.labelText,
  });
  final TextEditingController controller;
  final InputDecoration? decoration;
  final String? labelText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool show = false;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (c, v, _) {
        final deco = (widget.decoration ?? const InputDecoration()).copyWith(
          labelText: widget.labelText,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (v.text.isNotEmpty)
                IconButton(
                  tooltip: T('w_clear'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 18, color: hint),
                  onPressed: widget.controller.clear,
                ),
              IconButton(
                tooltip: show ? T('w_hide') : T('w_show'),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                  color: hint,
                ),
                onPressed: () => setState(() => show = !show),
              ),
            ],
          ),
        );
        return TextField(
          controller: widget.controller,
          obscureText: !show,
          textDirection: TextDirection.ltr,
          decoration: deco,
        );
      },
    );
  }
}

class Time12Field extends StatelessWidget {
  const Time12Field({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final s = context.read<AppState>();
    final parts = value.split(':');
    var h = int.tryParse(parts.isNotEmpty ? parts[0] : '18') ?? 18;
    var m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    var pm = h >= 12;
    var h12 = h % 12 == 0 ? 12 : h % 12;
    final ok = await showGlassDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) {
          Widget chip(String txt, bool on, VoidCallback tap) => Padding(
            padding: const EdgeInsets.all(4),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: tap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: on ? kPrimary : Colors.transparent,
                  border: Border.all(
                    color: on ? kPrimary : Theme.of(c).dividerColor,
                  ),
                ),
                child: Text(
                  txt,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: on ? Colors.white : null,
                  ),
                ),
              ),
            ),
          );
          return DairaDialog(
            title: label,
            confirmLabel: s.t('save'),
            onConfirm: () => Navigator.pop(c, 'ok'),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 1; i <= 12; i++)
                        chip('$i', h12 == i, () => setD(() => h12 = i)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final mm in const [0, 15, 30, 45])
                        chip(
                          mm.toString().padLeft(2, '0'),
                          m == mm,
                          () => setD(() => m = mm),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      chip(
                        s.lang == 'ar' ? 'ص' : 'AM',
                        !pm,
                        () => setD(() => pm = false),
                      ),
                      const SizedBox(width: 10),
                      chip(
                        s.lang == 'ar' ? 'م' : 'PM',
                        pm,
                        () => setD(() => pm = true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (ok != 'ok') return;
    final h24 = pm ? (h12 % 12) + 12 : (h12 % 12);
    onChanged(
      '${h24.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _pick(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.dividerColor),
          color: t.cardTheme.color?.withValues(alpha: 0.35),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 17, color: t.hintColor),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: t.hintColor),
                  ),
                  const SizedBox(height: 3),
                  // سطر واحد على طول: القيمة بتصغر لو الخانة ضيقة، ومش بتنزل سطر تاني.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      clock12(value),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.expand_more_rounded, size: 20, color: t.hintColor),
          ],
        ),
      ),
    );
  }
}

String clock12(dynamic v, {bool arabicDigits = false}) {
  final raw = (v ?? '').toString().trim();
  if (raw.isEmpty) return '';
  if (raw.contains('T')) {
    final d = DateTime.tryParse(raw)?.toLocal();
    return d == null ? '' : hm12(d.hour, d.minute, arabicDigits: arabicDigits);
  }
  final parts = raw.split(':');
  if (parts.length < 2) return '';
  final h = int.tryParse(parts[0].trim());
  final m = int.tryParse(parts[1].trim().split(RegExp(r'[^0-9]')).first);
  if (h == null || m == null) return '';
  return hm12(h, m, arabicDigits: arabicDigits);
}

String fmtTime(String? s, {bool full = false}) {
  if (s == null) return '';
  final raw = s.trim();
  if (raw.isEmpty) return '';
  final norm = raw.replaceFirst(' ', 'T');
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(norm);
  final d = DateTime.tryParse(hasZone ? norm : '${norm}Z')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  final hm = hm12(d.hour, d.minute);
  final now = DateTime.now();
  if (!full && d.year == now.year && d.month == now.month && d.day == now.day)
    return hm;
  return '${two(d.day)}/${two(d.month)}${full ? '/${d.year}' : ''} $hm';
}

/// حوار دايرة الموحّد: عنوان، سطر شرح اختياري، محتوى اختياري، وزرارين واضحين.
/// كل حوارات التطبيق بتتبني من هنا عشان الشكل يبقى واحد في كل مكان.
class DairaDialog extends StatelessWidget {
  const DairaDialog({
    super.key,
    required this.title,
    this.body,
    this.child,
    this.cancelLabel,
    required this.confirmLabel,
    this.danger = false,
    this.onConfirm,
    this.onCancel,
  });

  final String title;
  final String? body;
  final Widget? child;

  /// null يعني مفيش زرار إلغاء (حوار فيه زرار واحد بعرض كامل).
  final String? cancelLabel;
  final String confirmLabel;
  final bool danger;

  /// لو اتبعتوا، بيتنادوا بدل Navigator.pop (للحوارات اللي بترجّع قيمة).
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final glass = gGlass.value;
    final fg = glass ? (dark ? kCream : kOnWhite) : (dark ? kInk : kOnWhite);
    final ghostSide = (dark ? Colors.white : Colors.black).withValues(
      alpha: dark ? .16 : .12,
    );
    final btn = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    final cancel = cancelLabel == null
        ? null
        : OutlinedButton(
            onPressed: onCancel ?? () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              padding: EdgeInsets.zero,
              side: BorderSide(color: ghostSide),
              shape: btn,
              foregroundColor: fg,
              textStyle: const TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(cancelLabel!),
          );

    final confirm = FilledButton(
      onPressed: onConfirm ?? () => Navigator.pop(context, true),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        elevation: 0,
        backgroundColor: danger ? kDanger : (glass ? Colors.white : kPrimary),
        foregroundColor: danger ? Colors.white : (glass ? kOnWhite : kInk),
        side: danger
            ? BorderSide.none
            : (glass
                  ? const BorderSide(color: Color(0xFFCDD3DB))
                  : BorderSide.none),
        shape: btn,
        textStyle: const TextStyle(
          fontFamily: kAppFont,
          fontFamilyFallback: kAppFallback,
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: Text(confirmLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              height: 1.4,
              color: fg,
            ),
          ),
          if (body != null && body!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                body!,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: fg.withValues(alpha: .66),
                ),
              ),
            ),
          if (child != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: SingleChildScrollView(child: child!),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (cancel != null) Expanded(child: cancel),
              if (cancel != null) const SizedBox(width: 9),
              Expanded(child: confirm),
            ],
          ),
        ],
      ),
    );
  }
}

/// عنوان شيت دايرة: أيقونة دهبي + عنوان.
class DairaSheetHead extends StatelessWidget {
  const DairaSheetHead({super.key, required this.icon, required this.title});
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
    child: Row(
      children: [
        Icon(icon, size: 17, color: accentOn(context)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

/// صف موحّد في شيتات دايرة: أيقونة، عنوان، وأيقونة في الآخر لو محتاج.
class DairaSheetRow extends StatelessWidget {
  const DairaSheetRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.danger = false,
    this.trailing,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = danger ? kDanger : inkOn(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: (dark ? Colors.white : Colors.black).withValues(
              alpha: dark ? .06 : .04,
            ),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: danger ? kDanger : accentOn(context)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// يفتح DairaDialog ويرجّع true لو اتضغط الزرار الأساسي.
Future<bool> dairaAsk(
  BuildContext c,
  AppState s, {
  required String title,
  String? body,
  String? okLabel,
  bool danger = false,
  Widget? child,
  bool showCancel = true,
}) async {
  final r = await showGlassDialog<bool>(
    context: c,
    builder: (_) => DairaDialog(
      title: title,
      body: body,
      child: child,
      cancelLabel: showCancel ? s.t('cancel') : null,
      confirmLabel: okLabel ?? s.t('ok'),
      danger: danger,
    ),
  );
  return r == true;
}

/// تأكيد سريع: العنوان هو السؤال، والزرار باسم الفعل.
Future<bool> confirmDialog(
  BuildContext c,
  AppState s,
  String text, {
  String? okLabel,
  bool danger = false,
  String? body,
}) => dairaAsk(c, s, title: text, body: body, okLabel: okLabel, danger: danger);

/// Report any user, message or group with a reason.
Future<void> reportDialog(
  BuildContext c,
  AppState s,
  String type,
  Object id,
) async {
  final ctrl = TextEditingController();
  final title = {
    'user': 'report_user',
    'message': 'report_msg',
    'group': 'report_group',
  }[type]!;
  final ok = await showGlassDialog<bool>(
    context: c,
    builder: (_) => DairaDialog(
      title: s.t(title),
      child: TextField(
        controller: ctrl,
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(hintText: s.t('report_reason')),
      ),
      cancelLabel: s.t('cancel'),
      confirmLabel: s.t('report'),
    ),
  );
  if (ok != true) return;
  if (ctrl.text.trim().length < 3) {
    if (c.mounted) toast(c, s.t('reason_required'), kind: ToastKind.error);
    return;
  }
  try {
    await s.api.rpc('create_report', {
      'p_type': type,
      'p_id': '$id',
      'p_reason': ctrl.text.trim(),
    });
    if (c.mounted) toast(c, s.t('report_sent'), kind: ToastKind.done);
  } catch (e) {
    if (c.mounted) toast(c, s.err(e), kind: ToastKind.error);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 64,
            color: (gGlass.value ? Colors.white : kPrimary).withOpacity(0.6),
          ),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).hintColor, fontSize: 15),
          ),
        ],
      ),
    ),
  );
}

/// الصورة الكبيرة: حلقة كريمي رفيعة حوالين الصورة، ونقطة دهبي برّا الحلقة فوق يمين.
class DairaAvatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;
  final String? frame;

  /// بديل للصورة نفسها (بيتستخدم في الاختبارات عشان نرسم صورة حقيقية).
  final Widget? photoWidget;
  const DairaAvatar({
    super.key,
    this.photo,
    required this.name,
    this.size = 95,
    this.frame,
    this.photoWidget,
  });
  @override
  Widget build(BuildContext context) {
    // الحلقة لازقة في الصورة: فاصل صغير واحد حواليها على نفس المسافة في كل الاتجاهات،
    // والنقطة بتقعد في نص سماكة الحلقة بالظبط (نصها جوّه ونصها برّه).
    const stroke = 2.5;
    final gap = math.max(2.0, size * 0.03);
    final midR = size / 2 + gap + stroke / 2;
    final dotR = math.max(5.0, size * 0.055);
    final box = 2 * (midR + dotR) + 4;
    // الترتيب هو الإصلاح: الصورة، بعدها الإطار، والنقطة آخر حاجة بتترسم فوق الاتنين.
    // مفيش أي clip على الستاك، فالنقطة بتطلع دايرا كاملة مهما كانت الصورة أو الإطار.
    return SizedBox(
      width: box,
      height: box,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DairaRingPainter(
                midR: midR,
                dotR: dotR,
                stroke: stroke,
              ),
            ),
          ),
          photoWidget ??
              FramedAvatar(photo: photo, name: name, size: size, frame: frame),
          // النقطة آخر عنصر في الشجرة: فوق الصورة وفوق الإطار وفوق أي زخرفة.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DairaDotPainter(midR: midR, dotR: dotR),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// النقطة الدهبي لوحدها، بترسم فوق الصورة عشان تبان كاملة.
class _DairaDotPainter extends CustomPainter {
  final double midR;
  final double dotR;
  _DairaDotPainter({required this.midR, required this.dotR});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const d = 0.7071;
    canvas.drawCircle(
      c + Offset(midR * d, -midR * d),
      dotR,
      Paint()..color = kPink,
    );
  }

  @override
  bool shouldRepaint(covariant _DairaDotPainter old) =>
      old.midR != midR || old.dotR != dotR;
}

class _DairaRingPainter extends CustomPainter {
  final double midR;
  final double dotR;
  final double stroke;
  _DairaRingPainter({
    required this.midR,
    required this.dotR,
    this.stroke = 2.5,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    // الحلقة بتقف عند النقطة الصفرا وبتكمّل بعدها، والفجوة حواليها متساوية.
    final half = math.asin(math.min(1.0, dotR / midR)) + 0.06;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: midR),
      -math.pi / 4 + half,
      2 * math.pi - 2 * half,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = kCream,
    );
  }

  @override
  bool shouldRepaint(covariant _DairaRingPainter old) =>
      old.midR != midR || old.dotR != dotR || old.stroke != stroke;
}

/// بار التنقّل: حبة مينت بتتحرك بين التابات بحركة ناعمة، والأيقونة واللابل بيتحوّلوا معاها.
class DairaNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badge;
  const DairaNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge = 0,
  });
}

class DairaNavBar extends StatefulWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<DairaNavItem> items;
  const DairaNavBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.items,
  });

  static const double height = 66;

  /// شكل البيضة النعناع اللي ورا الأيقونة المختارة: أعرض من إنها عالية.
  static const double pillW = 44;
  static const double pillH = 32;

  /// مكانها فوق: الأيقونة المختارة في نص صندوقها (38) + مسافة 2 فوق، فمركزها 21.
  static const double pillTop = 21 - pillH / 2;

  @override
  State<DairaNavBar> createState() => _DairaNavBarState();
}

class _DairaNavBarState extends State<DairaNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late double _from = widget.index.toDouble();
  late double _to = widget.index.toDouble();

  @override
  void didUpdateWidget(DairaNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _from = _cur;
      _to = widget.index.toDouble();
      _c.forward(from: 0);
    } else if (old.items.length != widget.items.length) {
      _from = _to = widget.index.toDouble();
    }
  }

  double get _cur =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final idle = dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280);
    return Material(
      color: dark ? const Color(0xFF14161F) : Colors.white,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: DairaNavBar.height,
          child: LayoutBuilder(
            builder: (c, cons) {
              final slot = cons.maxWidth / widget.items.length;
              // دايرا صغيرة حوالين الأيقونة المختارة بس.
              final pillW = DairaNavBar.pillW;
              return AnimatedBuilder(
                animation: _c,
                builder: (c, _) {
                  final x = slot * _cur + (slot - pillW) / 2;
                  return Stack(
                    children: [
                      Positioned(
                        left: rtl ? null : x,
                        right: rtl ? x : null,
                        top: DairaNavBar.pillTop,
                        width: pillW,
                        height: DairaNavBar.pillH,
                        child: Container(
                          decoration: BoxDecoration(
                            color: kSlateText,
                            borderRadius: BorderRadius.circular(
                              DairaNavBar.pillH / 2,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            Expanded(child: _item(context, i, dark, idle)),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext c, int i, bool dark, Color idle) {
    final sel = i == widget.index;
    final it = widget.items[i];
    Widget icon = Icon(
      sel ? it.selectedIcon : it.icon,
      size: 24,
      color: sel ? const Color(0xFF0B0E13) : idle,
    );
    if (it.badge > 0) {
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          PositionedDirectional(
            top: -6,
            start: -10,
            child: CountBadge(count: it.badge, height: 17),
          ),
        ],
      );
    }
    return InkWell(
      onTap: () => widget.onSelect(i),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: SizedBox(
        height: DairaNavBar.height,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(top: sel ? 2 : 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: SizedBox(
                  key: ValueKey<bool>(sel),
                  height: 38,
                  child: Center(child: icon),
                ),
              ),
            ),
            ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: sel
                    ? Padding(
                        padding: EdgeInsets.zero,
                        child: Text(
                          it.label,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: kSlateText,
                          ),
                        ),
                      )
                    : const SizedBox(width: 1, height: 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// كاش لينكات الصور الموقّعة: بيمنع إن كل صورة تتطلب لينك جديد كل مرة
/// (وده اللي كان بيخلي العارض يفضى ويبان كأنه بيعيد التحميل).
final Map<String, String> _signedUrlCache = {};

class SignedImage extends StatefulWidget {
  final String bucket, path;
  final double? width, height;
  final int? cacheWidth;
  final Widget? fallback;
  final BoxFit fit;

  /// للاختبارات والصور التوضيحية بس: لو اتحط، بيترسم من غير شبكة.
  static Widget Function(String path, BoxFit fit)? debugBuilder;

  /// تسخين مسبق: بيجيب لينك الصور الجاية ويفكّها في الكاش قبل ما المستخدم
  /// يسحب عليها، فالسحب بين الصور يبقى فوري من غير شاشة فاضية.
  static Future<void> warm(BuildContext context, String bucket, Iterable<String> paths) async {
    final api = context.read<AppState>().api;
    for (final p in paths) {
      final k = '$bucket/$p';
      if (_signedUrlCache.containsKey(k)) continue;
      try {
        final u = await api.signedUrl(bucket, p);
        if (u != null) _signedUrlCache[k] = u;
      } catch (_) {}
    }
  }
  const SignedImage({
    super.key,
    required this.bucket,
    required this.path,
    this.width,
    this.height,
    this.cacheWidth,
    this.fallback,
    this.fit = BoxFit.cover,
  });
  @override
  State<SignedImage> createState() => _SignedImageState();
}

class _SignedImageState extends State<SignedImage> {
  Future<String?>? f;

  String get _key => '${widget.bucket}/${widget.path}';

  Future<String?> _resolve() async {
    final c = _signedUrlCache[_key];
    if (c != null) return c;
    final u = await context.read<AppState>().api.signedUrl(widget.bucket, widget.path);
    if (u != null) _signedUrlCache[_key] = u;
    return u;
  }

  @override
  void initState() {
    super.initState();
    f = _resolve();
  }

  @override
  void didUpdateWidget(SignedImage o) {
    super.didUpdateWidget(o);
    if (o.path != widget.path) f = _resolve();
  }

  @override
  Widget build(BuildContext context) {
    final dbg = SignedImage.debugBuilder;
    if (dbg != null) return dbg(widget.path, widget.fit);
    return FutureBuilder<String?>(
      future: f,
      builder: (_, snap) {
        final fb =
            widget.fallback ??
            SizedBox(width: widget.width, height: widget.height);
        if (!snap.hasData || snap.data == null) return fb;
        return Image.network(
          snap.data!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          cacheWidth: widget.cacheWidth,
          errorBuilder: (_, __, ___) => fb,
        );
      },
    );
  }
}

const _arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

String arNum(Object? v) {
  final src = '${v ?? ''}';
  if (gLang == 'en') return src;
  final b = StringBuffer();
  for (final ch in src.split('')) {
    final i = '0123456789'.indexOf(ch);
    b.write(i >= 0 ? _arDigits[i] : ch);
  }
  return b.toString();
}

/// رقم كمية بصيغة اللغة الحالية: 50,000 في الإنجليزي و٥٠٠٠٠ في العربي.
/// بيتستخدم مع النقط والدقايق والماتشات، مش مع السنين ولا الأكواد.
String qty(Object? v) {
  final src = arNum(v);
  if (gLang != 'en') return src;
  final neg = src.startsWith('-');
  final body = neg ? src.substring(1) : src;
  final dot = body.indexOf('.');
  final whole = dot < 0 ? body : body.substring(0, dot);
  final rest = dot < 0 ? '' : body.substring(dot);
  if (whole.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(whole)) return src;
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '${neg ? '-' : ''}$b$rest';
}

class AiMark extends StatelessWidget {
  final double size;
  const AiMark({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _AiMarkPainter()),
  );
}

class _AiMarkPainter extends CustomPainter {
  void _star(Canvas canvas, Offset c, double outer, double inner, Color color) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final ang = -math.pi / 2 + i * math.pi / 4;
      final rr = i.isEven ? outer : inner;
      final pt = Offset(c.dx + rr * math.cos(ang), c.dy + rr * math.sin(ang));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, s, s),
        Radius.circular(s * 0.28),
      ),
      Paint()..color = kCardDark,
    );
    const half = 0.42;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: s * 0.30),
      -math.pi / 4 + half,
      2 * math.pi - 2 * half,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.075
        ..strokeCap = StrokeCap.round
        ..color = kCream,
    );
    _star(canvas, c, s * 0.13, s * 0.045, kPink);
    _star(canvas, Offset(s * 0.70, s * 0.27), s * 0.065, s * 0.022, kSlate);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// علامة المساعد لوحدها من غير أي خلفية: حلقة كريمي مفتوحة (فتحة ٥٢ درجة فوق
/// يمين)، نجمة دهبي مجوّفة في النص، ولمعة مينت في الفتحة. المقاسات مأخوذة من
/// ملف الأفاتار ٢٩٥×٢٩٥ بالنسبة للضلع.
class MarkGlyph extends StatelessWidget {
  final double size;
  const MarkGlyph({super.key, this.size = 38});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _MarkGlyphPainter()),
  );
}

class _MarkGlyphPainter extends CustomPainter {
  static const _gold = Color(0xFFE8B96B);
  static const _mint = Color(0xFF5ECCA9);

  void _sparkle(Canvas canvas, Offset c, double r, double waist, Color color) {
    final p = Path();
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final pt = c + Offset(r * math.cos(a), r * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      final mid = a + math.pi / 4;
      final ctrl = c + Offset(waist * math.cos(mid), waist * math.sin(mid));
      final next =
          c +
          Offset(r * math.cos(a + math.pi / 2), r * math.sin(a + math.pi / 2));
      p.quadraticBezierTo(ctrl.dx, ctrl.dy, next.dx, next.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final gap = math.pi * 52 / 180;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: s * 0.330),
      -math.pi / 4 + gap / 2,
      2 * math.pi - gap,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.0525
        ..strokeCap = StrokeCap.round
        ..color = kCream,
    );
    _sparkle(canvas, c, s * 0.178, s * 0.052, _gold);
    _sparkle(
      canvas,
      c + Offset(s * 0.232, -s * 0.263),
      s * 0.061,
      s * 0.018,
      _mint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// وش «مربع الجلي»: مربع بحواف ١٨/٦٢، تدرّج ١٤٥ درجة من اللون المخلوط بأبيض
/// للّون نفسه، ظل جوّه من فوق (0 -6 12 أسود ١٢٪)، ولمعة بيضة ١٨×٩ عند (١٢، ١١)
/// بزاوية -١٨. العلامة في النص. الشكل ثابت؛ الحركة بتيجي من JellyMotion.
class JellyCubeFace extends StatelessWidget {
  final double size;
  final Color accent;
  final Widget? child;
  const JellyCubeFace({
    super.key,
    this.size = 62,
    this.accent = kPrimary,
    this.child,
  });
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 18 / 62);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: const Alignment(-0.62, -0.78),
          end: const Alignment(0.62, 0.78),
          colors: [Color.lerp(accent, Colors.white, 0.15)!, accent],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _CubeInnerShadow(radius.topLeft.x)),
            ),
            Positioned(
              left: size * 12 / 62,
              top: size * 11 / 62,
              child: Transform.rotate(
                angle: -18 * math.pi / 180,
                child: Container(
                  width: size * 18 / 62,
                  height: size * 9 / 62,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(size),
                  ),
                ),
              ),
            ),
            Center(
              child: SizedBox(
                width: size * 0.62,
                height: size * 0.62,
                child: child ?? MarkGlyph(size: size * 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// وش زر المساعد: الشكل القديم بالحرف (سطح غامق زي ما هو، من غير تدرّج ولا لمعة)
/// أو مكعب الجلي الأخضر لو kJellyLook اتغيّر.
class AssistantFace extends StatelessWidget {
  final double size;
  const AssistantFace({super.key, this.size = 62});
  @override
  Widget build(BuildContext context) {
    if (kJellyLook == JellyLook.green) {
      return JellyCubeFace(size: size, accent: kAssistantCube);
    }
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: kCardDark, shape: BoxShape.circle),
      child: Center(child: AiMark(size: size * 40 / 62)),
    );
  }
}

/// وش أفاتار الهيدر في شات المساعد بنفس قاعدة التبديل.
class AssistantAvatarFace extends StatelessWidget {
  final double size;
  const AssistantAvatarFace({super.key, this.size = 42});
  @override
  Widget build(BuildContext context) {
    if (kJellyLook == JellyLook.green) {
      return JellyCubeFace(size: size, accent: kAssistantCube);
    }
    return ClipOval(
      child: Image.asset(
        'assets/assistant_avatar.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _CubeInnerShadow extends CustomPainter {
  final double radius;
  _CubeInnerShadow(this.radius);
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.clipRRect(rrect);
    canvas.drawRRect(
      rrect.shift(const Offset(0, -6)).inflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  bool shouldRepaint(covariant _CubeInnerShadow old) => old.radius != radius;
}

/// حركة «الجلي» بس، من غير أي تغيير في الشكل: بيتط ٠٫٩٦ مع الضغط، بيتمطط
/// ويميل ناحية السحب، بيرجع بسبرينج exp(-15t)·cos(13t)، وبيتربند لو عدّى
/// حدوده. بيلف حوالين أي widget من غير ما يغيّر لونه ولا شكله.
class JellyMotion extends StatefulWidget {
  final Widget child;
  final double size;
  final bool demo; // سيناريو الفيديو
  final bool interactive; // يسحب بالصباع
  final VoidCallback? onTap;
  const JellyMotion({
    super.key,
    required this.child,
    this.size = 62,
    this.demo = false,
    this.interactive = false,
    this.onTap,
  });
  @override
  State<JellyMotion> createState() => _JellyMotionState();
}

class _JellyMotionState extends State<JellyMotion>
    with SingleTickerProviderStateMixin {
  static const double _pressScale = 0.96; // scale(0.96)
  static const Cubic _pressIn = Cubic(
    0.2,
    0.8,
    0.2,
    1,
  ); // cubic-bezier(.2,.8,.2,1)
  static const Cubic _pressOut = Cubic(
    0.2,
    0.9,
    0.34,
    1.16,
  ); // cubic-bezier(.2,.9,.34,1.16)
  static const double _maxStretch = 0.18; // min(0.18, dist/280)
  static const double _stretchDiv = 280;
  static const double _settle = 0.48; // بيستقر في ٠٫٤٨ ثانية
  static const double _demoLoop = 5000;

  Offset _offset = Offset.zero;
  double _stretch = 0;
  double _angle = 0;
  double _press = 1;
  double _t = 0;

  Offset _from = Offset.zero;
  double _fromStretch = 0;
  double _fromAngle = 0;
  double _releaseAt = -1;
  bool _dragging = false;
  Offset? _down;

  Ticker? _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (widget.demo) _ticker!.start();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  /// التيكر بيشتغل وقت الحاجة بس: في الديمو، أو وقت السحب والرجوع.
  void _wake() {
    if (_ticker?.isActive ?? false) return;
    _last = Duration.zero;
    _ticker?.start();
  }

  void _setFromDrag(Offset raw) {
    final max = widget.size * 1.6;
    double f(double v) {
      final a = v.abs();
      if (a <= max) return v;
      final over = a - max;
      return v.sign * (max + over * 0.35 / (1 + over / 28));
    }

    _offset = Offset(f(raw.dx), f(raw.dy));
    final dist = _offset.distance;
    _stretch = math.min(_maxStretch, dist / _stretchDiv);
    _angle = dist < 1 ? 0 : math.atan2(_offset.dy, _offset.dx);
  }

  void _release() {
    _from = _offset;
    _fromStretch = _stretch;
    _fromAngle = _angle;
    _releaseAt = _t;
  }

  void _tick(Duration d) {
    final dt = ((d - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = d;
    _t += dt;
    if (widget.demo) {
      _runDemo(_t);
    } else {
      final since = _t - _releaseAt;
      if (_releaseAt >= 0 && since < _settle) {
        final env = math.exp(-15 * since);
        final k = env * math.cos(13 * since);
        final k2 = env * math.sin(13 * since) / 13;
        _offset = _from * k;
        _stretch = _fromStretch * k + 0.4 * _fromStretch * k2;
        _angle = _fromAngle;
      } else if (_releaseAt >= 0) {
        _offset = Offset.zero;
        _stretch = 0;
        _releaseAt = -1;
      }
      if (!_dragging && _releaseAt < 0) _press = 1;
    }
    if (mounted) setState(() {});
    final idle = !widget.demo && !_dragging && _releaseAt < 0;
    if (idle && (_ticker?.isActive ?? false)) _ticker!.stop();
  }

  /// ٠–٠٫٧ ساكن · ٠٫٧ ضغط · ٠٫٩–١٫٧ سحب وتمطيط · ١٫٧ إفلات وارتجاع · وبعدها ساكن.
  void _runDemo(double t) {
    final s = (t * 1000) % _demoLoop / 1000;
    if (s < 0.7) {
      _offset = Offset.zero;
      _stretch = 0;
      _angle = 0;
      _press = 1;
      _releaseAt = -1;
    } else if (s < 0.9) {
      _press =
          1 -
          (1 - _pressScale) *
              _pressIn.transform(((s - 0.7) / 0.2).clamp(0.0, 1.0));
      _offset = Offset.zero;
      _stretch = 0;
      _angle = 0;
    } else if (s < 1.7) {
      final e = Curves.easeInOut.transform(((s - 0.9) / 0.8).clamp(0.0, 1.0));
      const dir = Offset(1, -0.55);
      final d = dir / dir.distance;
      _press = _pressScale;
      _offset = d * (58 * e);
      _stretch = math.min(_maxStretch, _offset.distance / _stretchDiv);
      _angle = math.atan2(d.dy, d.dx);
    } else if (s < 2.18) {
      final tau = s - 1.7;
      final env = math.exp(-15 * tau);
      final k = env * math.cos(13 * tau);
      final k2 = env * math.sin(13 * tau) / 13;
      const dir = Offset(1, -0.55);
      final d = dir / dir.distance;
      final st = math.min(_maxStretch, 58 / _stretchDiv);
      _offset = d * 58 * k;
      _stretch = st * k + 0.4 * st * k2;
      _angle = math.atan2(d.dy, d.dx);
      _press =
          1 -
          (1 - _pressScale) *
              (1 - _pressOut.transform(((s - 1.7) / 0.45).clamp(0.0, 1.0)));
    } else {
      _offset = Offset.zero;
      _stretch = 0;
      _angle = 0;
      _press = 1;
      _releaseAt = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget w = Transform.translate(
      offset: _offset,
      child: Transform.scale(
        scale: _press,
        child: Transform.rotate(
          angle: _angle,
          child: Transform.scale(
            scaleX: 1 + _stretch,
            scaleY: 1 - _stretch * 0.6,
            child: Transform.rotate(angle: -_angle, child: widget.child),
          ),
        ),
      ),
    );
    if (widget.interactive) {
      w = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          _wake();
          setState(() => _press = _pressScale);
        },
        onTapCancel: () => setState(() => _press = 1),
        onTapUp: (_) => setState(() => _press = 1),
        onTap: widget.onTap,
        onPanStart: (d) {
          _wake();
          _down = d.globalPosition;
          setState(() {
            _dragging = true;
            _press = _pressScale;
            _offset = Offset.zero;
            _releaseAt = -1;
          });
        },
        onPanUpdate: (d) {
          final down = _down;
          if (down != null)
            setState(() => _setFromDrag(d.globalPosition - down));
        },
        onPanEnd: (_) => setState(() {
          _dragging = false;
          _press = 1;
          _release();
        }),
        onPanCancel: () => setState(() {
          _dragging = false;
          _press = 1;
          _release();
        }),
        child: w,
      );
    }
    return w;
  }
}

/// A short message that appears at the bottom of the screen for a moment.
/// بانر جوه الشاشة بيفضل لحد ما المستخدم يدوس على الزر أو يقفله.
/// بيتحط فوق شريط الكتابة، بخط رفيع بلون الحالة، ومن غير أي أحمر لو مفيش خطأ.
class InlineBanner extends StatelessWidget {
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onClose;
  final IconData icon;
  final bool busy;
  final Color? accent;
  const InlineBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
    this.icon = Icons.lock_outline_rounded,
    this.busy = false,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final a = accent ?? kSlateText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: a.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: a.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 15, color: a),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
            const SizedBox(width: 8),
            if (onAction != null)
              FilledButton(
                onPressed: busy ? null : onAction,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: busy
                    ? const BlockWait(size: 18)
                    : Text(
                        actionLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            TextButton(
              onPressed: onClose,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: Theme.of(context).hintColor,
              ),
              child: Text(T('cancel'), style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

enum ToastKind { info, done, error }

/// كل رسائل الأسفل (تم الحفظ، اتنسخ، أخطاء) بتفضل ظاهرة المدة دي، من مكان واحد.
const Duration kToastHold = Duration(seconds: 2);

void showToast(
  BuildContext context,
  String message, {
  ToastKind kind = ToastKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final text = message.trim();
  if (text.isEmpty) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ToastHost(
      message: text,
      kind: kind,
      actionLabel: actionLabel,
      onAction: onAction,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _ToastHost extends StatefulWidget {
  const _ToastHost({
    required this.message,
    required this.kind,
    required this.onDone,
    this.actionLabel,
    this.onAction,
  });
  final String? actionLabel;
  final VoidCallback? onAction;
  final String message;
  final ToastKind kind;
  final VoidCallback onDone;
  @override
  State<_ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<_ToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(kToastHold, _close);
  }

  Future<void> _close() async {
    if (!mounted) return;
    await _c.reverse();
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = switch (widget.kind) {
      ToastKind.done => kSlateText,
      ToastKind.error => kDanger,
      ToastKind.info => Theme.of(context).hintColor,
    };
    final icon = switch (widget.kind) {
      ToastKind.done => Icons.check_rounded,
      ToastKind.error => Icons.close_rounded,
      ToastKind.info => Icons.info_outline_rounded,
    };
    // فوق الشريط العايم على طول: الرسالة عمرها ما تغطّيه.
    final bottom = toastBottom(context);
    return Stack(
      children: [
        // ضغطة بره الرسالة تقفلها على طول (والضغطة بتوصل للزرار اللي وراها كمان).
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _timer?.cancel();
              _close();
            },
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: bottom,
          child: FadeTransition(
            opacity: _c,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.18),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Material(
                  color: Colors.transparent,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 330),
                      child: kToastStyle != 0
                          ? ToastDesign(
                              style: kToastStyle,
                              message: widget.message,
                              kind: widget.kind,
                              actionLabel: widget.actionLabel,
                              onAction: widget.onAction,
                              onClose: () {
                                _timer?.cancel();
                                _close();
                              },
                            )
                          : Container(
                              padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF121A17),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.5),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.16),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(icon, size: 15, color: accent),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      widget.message,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.45,
                                        color: Color(0xFFE9F1EE),
                                      ),
                                    ),
                                  ),
                                  if (widget.actionLabel != null) ...[
                                    const SizedBox(width: 10),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        widget.onAction?.call();
                                        _timer?.cancel();
                                        _close();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          widget.actionLabel!,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: kSlateText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// خلفية التطبيق (غامق بس): أساس كحلي، وهج دافي فوق شمال، حلقات مدار فوق يمين،
/// وهج تركواز تحت يمين، ونجوم صغيرة. بتترسم بالكود فبتتظبط على أي مقاس.
/// قوة الطبقة الخفيفة على الشاشات المفتوحة فوق الرئيسية (إعدادات، تواصل معنا، إلخ).
const kBgSoften = 0.55;

/// طبقة خفيفة تحت المحتوى فقط، لشاشات التابات اللي فيها كلام كتير (قائمة الشات).
class SoftLayer extends StatelessWidget {
  final Widget child;
  const SoftLayer({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return child;
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: const Color(0xFF111620).withValues(alpha: kBgSoften),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class AppBackground extends StatelessWidget {
  final Widget child;

  /// 0 = الخلفية كاملة. أكبر من 0 = طبقة غامقة خفيفة فوقها عشان النص يبان أكتر.
  final double soften;
  const AppBackground({super.key, required this.child, this.soften = 0});
  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark)
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: child,
      );
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _AppBgPainter())),
        ),
        if (soften > 0)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF111620).withValues(alpha: soften),
            ),
          ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _AppBgPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF111620));
    void glow(Offset o, double r, Color col) => c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [col, Colors.transparent],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    glow(
      Offset(w * 0.14, h * 0.10),
      w * 0.75,
      const Color(0xFFC8A464).withValues(alpha: 0.13),
    );
    glow(
      Offset(w * 0.90, h * 0.88),
      w * 0.85,
      const Color(0xFF3B5BDB).withValues(alpha: 0.14),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.07);
    final o = Offset(w * 0.80, h * 0.14);
    for (final r in [w * 0.19, w * 0.29, w * 0.40]) {
      c.drawCircle(o, r, ring);
    }
    // النقطة الدهبي اللي كانت على الحلقة اتشالت: كانت بتقع تحت سهم الرجوع
    // وبتتبان كأنها حاجة زيادة في الشريط.
    final box = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.05);
    // مفيش أي شكل مستطيل بيطلع من برّه حدود الشاشة: كان بيتقص على الطرف
    // وبيبان كأنه كارت مقطوع ورا شريط التابات.
    // مفيش دايرا زخرفية تحت: كانت بتترسم ورا شريط التابات.
    // النجيمات الزخرفية في الخلفية اتشالت: كانت بتقع على حرف الكروت
    // وبتتبان كأنها سهم أو بقايا عنصر.
  }

  @override
  bool shouldRepaint(covariant _AppBgPainter old) => false;
}

/// انتظار موحّد: البلوكات بتظهر بعد ٤٠٠ مللي بس، عشان التحميل السريع مايومضش.
class BlockWait extends StatefulWidget {
  final double size;
  final Color? color;
  final int delayMs;
  const BlockWait({super.key, this.size = 34, this.color, this.delayMs = 400});
  @override
  State<BlockWait> createState() => _BlockWaitState();
}

class _BlockWaitState extends State<BlockWait> {
  Timer? _t;
  bool _show = false;
  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: widget.delayMs), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final col = widget.color ?? (dark ? Colors.white : const Color(0xFF14181F));
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedOpacity(
        opacity: _show ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: DairaLoader(size: widget.size, color: col),
      ),
    );
  }
}

/// لودر دايرة = Orbit Pair من UI Moments بالقيم الحرفية:
/// مسار دايرة inset ١٨٪ بحد سمكه ٣٪ من المقاس وبشفافية ٠.٢، ونجمتين
/// (نقطتين) بيتلفوا ٣٦٠° في ١.٤ ثانية بـcubic-bezier(.45,.05,.55,.95)،
/// واحدة عكس التانية، والنقطة قطرها ١٦٪ على نصف قطر ٣٠٪، وبتتنفس
/// ١ → ٠.٥٥ → ١ في نص المدة بـease-in-out.
class DairaLoader extends StatefulWidget {
  final double size;
  final Color? color;
  const DairaLoader({super.key, this.size = 72, this.color});
  @override
  State<DairaLoader> createState() => _DairaLoaderState();
}

class _DairaLoaderState extends State<DairaLoader>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 1400);
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: _period,
  )..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final col = widget.color ?? (dark ? Colors.white : const Color(0xFF14181F));
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: c,
        builder: (_, __) => CustomPaint(
          painter: _OrbitPairPainter(t: still ? 0 : c.value, color: col),
        ),
      ),
    );
  }
}

class _OrbitPairPainter extends CustomPainter {
  final double t;
  final Color color;
  _OrbitPairPainter({required this.t, required this.color});

  static const _orbit = Cubic(.45, .05, .55, .95);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final ctr = size.center(Offset.zero);
    final stroke = s * .03;
    // المسار: inset ١٨٪ وشفافية ٠.٢
    canvas.drawCircle(
      ctr,
      (s - s * .18 * 2) / 2 - stroke / 2,
      Paint()
        ..color = color.withValues(alpha: .2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final eased = _orbit.transform(t.clamp(0.0, 1.0));
    final pulse = Curves.easeInOut.transform(((t * 2) % 1.0));
    final scale = 1 - .45 * math.sin(pulse * math.pi);
    final dotR = s * .16 / 2;
    final radius = s * .30;
    for (final dir in const [1.0, -1.0]) {
      final a = dir * 2 * math.pi * eased - math.pi / 2;
      canvas.drawCircle(
        ctr + Offset(math.cos(a) * radius, math.sin(a) * radius),
        dotR * scale,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPairPainter o) =>
      o.t != t || o.color != color;
}

class _LoaderPainter extends CustomPainter {
  final double t;
  final Color color;
  _LoaderPainter(this.t, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final side = s.shortestSide;
    final stroke = side * 0.035;
    final mid = s.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      var u = (t - i / 3) % 1.0;
      if (u < 0) u += 1;
      final grow = Curves.easeOutCubic.transform((u / 0.8).clamp(0.0, 1.0));
      final scale = 0.15 + 0.85 * grow;
      final rot = math.pi / 2 * grow;
      final op = (u < 0.12 ? u / 0.12 : (u > 0.6 ? (1 - (u - 0.6) / 0.4) : 1.0))
          .clamp(0.0, 1.0);
      final side2 = (side - stroke) * scale;
      canvas.save();
      canvas.translate(mid.dx, mid.dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side2, height: side2),
          Radius.circular(side2 * 0.12),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeJoin = StrokeJoin.round
          ..color = color.withValues(alpha: op),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LoaderPainter old) =>
      old.t != t || old.color != color;
}

/// «حركة جيلي»: بيتط مع الضغط، بيتمطط ويميل مع السحب، وبيرجع بسبرينج.
/// بيلف حوالين أي widget من غير ما يغيّر شكله.
class JellyPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const JellyPress({super.key, required this.child, this.onTap});
  @override
  State<JellyPress> createState() => _JellyPressState();
}

class _JellyPressState extends State<JellyPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  double _sx = 1, _sy = 1, _rot = 0;
  double _fromSx = 1, _fromSy = 1, _fromRot = 0;
  Offset _pull = Offset.zero;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _apply(double dx, double dy) {
    if (_c.isAnimating) _c.stop();
    _pull += Offset(dx, dy);
    final k = (_pull.distance / 200).clamp(0.0, 1.0);
    setState(() {
      _sx = 1 + 0.18 * k;
      _sy = 1 - 0.12 * k;
      _rot = (_pull.dx * 0.0010).clamp(-0.16, 0.16);
    });
  }

  void _squish() {
    _c.stop();
    setState(() {
      _sx = 1.06;
      _sy = 0.92;
      _rot = 0;
    });
  }

  void _release() {
    _fromSx = _sx;
    _fromSy = _sy;
    _fromRot = _rot;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _squish(),
    onTapCancel: _release,
    onTapUp: (_) {
      _release();
      widget.onTap?.call();
    },
    onPanStart: (_) {
      _c.stop();
      _pull = Offset.zero;
    },
    onPanUpdate: (d) => _apply(d.delta.dx, d.delta.dy),
    onPanEnd: (_) => _release(),
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        var sx = _sx, sy = _sy, rot = _rot;
        if (_c.isAnimating) {
          final t = Curves.elasticOut.transform(_c.value);
          sx = _fromSx + (1 - _fromSx) * t;
          sy = _fromSy + (1 - _fromSy) * t;
          rot = _fromRot + (0 - _fromRot) * t;
        }
        return JellyShell(sx: sx, sy: sy, rot: rot, child: widget.child);
      },
    ),
  );
}

/// نفس التحويل بقيم ثابتة، عشان نقدر نرندر الحالات في الاختبار.
class JellyShell extends StatelessWidget {
  final Widget child;
  final double sx, sy, rot;
  const JellyShell({
    super.key,
    required this.child,
    this.sx = 1,
    this.sy = 1,
    this.rot = 0,
  });
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: rot,
    child: Transform.scale(scaleX: sx, scaleY: sy, child: child),
  );
}

/// درج المرفقات فوق مربع الكتابة: سطر «المرفقات» وعددها، وتحته شرائح لكل ملف
/// فيها الاسم وزر X يشيلها.
class AttachDrawer extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final ValueChanged<int> onRemove;
  final String title;
  const AttachDrawer({
    super.key,
    required this.items,
    required this.onRemove,
    this.title = '',
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final line = (t.brightness == Brightness.dark ? Colors.white : Colors.black)
        .withValues(alpha: 0.08);
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 0),
      decoration: BoxDecoration(
        color: t.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border.all(color: line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  title.isEmpty ? T('w_attachments') : title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: kSlate.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${items.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: kSlateText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < items.length; i++)
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(9, 6, 4, 6),
                    decoration: BoxDecoration(
                      color: t.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.55,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[i]['kind'] == 'img'
                              ? Icons.image_outlined
                              : Icons.picture_as_pdf_outlined,
                          size: 15,
                          color: t.hintColor,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Text(
                            '${items[i]['name'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 2),
                        InkWell(
                          onTap: () => onRemove(i),
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: t.hintColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// سطح زجاجي: بلور حقيقي للي وراه + طبقة خفيفة + حد شعري رفيع.
/// بيتستخدم للكروت والشيتات والقوايم وشريط التابات.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final double blur;
  final double tint;
  final bool edge;
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 20,
    this.padding = EdgeInsets.zero,
    this.blur = 18,
    this.tint = 0.06,
    this.edge = true,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (dark ? Colors.white : Colors.black).withValues(alpha: tint),
            borderRadius: r,
            border: edge
                ? Border.all(
                    color: Colors.white.withValues(alpha: dark ? 0.10 : 0.45),
                    width: 0.8,
                  )
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// بند في شريط التابات الزجاجي.
class GlassTabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
  const GlassTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge = 0,
  });
}

/// نابض واحد بيتحرك بخطوات زمنية زي ما UIKit بتعمل: a = w2(target - x) - 2*zeta*w*v
class _SpringSim {
  double x;
  double v = 0;
  double target;
  double omega;
  double zeta;
  _SpringSim({required this.x, required this.omega, required this.zeta})
    : target = x;
  bool get atRest => (x - target).abs() < 0.05 && v.abs() < 0.5;
  void jumpTo(double value) {
    x = value;
    target = value;
    v = 0;
  }

  void tick(double dt) {
    // خطوات صغيرة جوه الفريم: لو الفريم اتأخر (٣٠ فريم/ث أو أقل) التكامل
    // المباشر بيقلب ويكبر لوحده، فبنقسّم الزمن لخطوات ≤ ١/٢٤٠ ثانية.
    var left = dt;
    while (left > 1e-6) {
      final h = math.min(left, 1 / 240);
      final a = omega * omega * (target - x) - 2 * zeta * omega * v;
      v += a * h;
      x += v * h;
      left -= h;
    }
  }
}

/// ظل ناعم بره الكبسولة بس: جوّه الكبسولة مفيش أي حاجة بتترسم، عشان الزجاج
/// الشفاف ميبانش تحته كبسولة سودة تانية.
class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter({required this.radius, required this.dark});
  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius)),
      );
    canvas.save();
    // نقص الشكل نفسه من مساحة الرسم، فالظل يبان حواليه من بره وبس
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect.inflate(80)),
        shape,
      ),
    );
    canvas.drawPath(
      shape.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.25 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter old) =>
      old.dark != dark || old.radius != radius;
}

/// إطار الكبسولة: لمعة قوية فوق، خفيف على الجناب، ولمعة صغيرة تحت.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius, required this.dark});
  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(radius),
    );
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark
          ? [
              Colors.white.withValues(alpha: 0.55),
              Colors.white.withValues(alpha: 0.11),
              Colors.white.withValues(alpha: 0.06),
              Colors.white.withValues(alpha: 0.24),
            ]
          : [
              Colors.white.withValues(alpha: 0.95),
              Colors.white.withValues(alpha: 0.45),
              Colors.white.withValues(alpha: 0.34),
              Colors.white.withValues(alpha: 0.60),
            ],
      stops: const [0.0, 0.34, 0.82, 1.0],
    ).createShader(rect);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..isAntiAlias = true
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) =>
      old.dark != dark || old.radius != radius;
}

/// إطار العدسة: رفيع ولامع من فوق، ولمعة داخلية على الجزء العلوي.
class _LensRimPainter extends CustomPainter {
  const _LensRimPainter({required this.radius, required this.dark});
  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  Colors.white.withValues(alpha: 0.60),
                  Colors.white.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.20),
                ]
              : [
                  Colors.white.withValues(alpha: 1.0),
                  Colors.white.withValues(alpha: 0.55),
                  Colors.white.withValues(alpha: 0.62),
                ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    // لمعة علوية جوّه العدسة
    final hi = RRect.fromRectAndRadius(
      rect.deflate(2.2),
      Radius.circular(radius - 2.2),
    );
    canvas.drawRRect(
      hi,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.20 : 0.45),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.62],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LensRimPainter old) =>
      old.dark != dark || old.radius != radius;
}

/// انكسار على حرف الزجاج بالشيدر. غيّر السطر ده لوحده عشان تشغّله أو تقفله.
/// لو الجهاز مش داعم الشيدر، الشريط بيرجع للضباب العادي لوحده.
const bool kGlassRefraction = true;

/// تحميل برنامج الشيدر مرة واحدة، والفشل معناه رجوع للضباب العادي.
class GlassRim {
  static ui.FragmentProgram? _program;
  static bool _tried = false;

  static Future<void> ensure() async {
    if (_tried) return;
    _tried = true;
    try {
      _program = await ui.FragmentProgram.fromAsset('shaders/glass_rim.frag');
    } catch (_) {
      _program = null;
    }
  }

  static bool get ready => _program != null;

  /// فلتر الانكسار، أو null لو الشيدر مش متاح (ساعتها بنستخدم الضباب بس).
  static ui.ImageFilter? filter({
    required Size size,
    required double radius,
    required double dpr,
  }) {
    final p = _program;
    if (p == null) return null;
    try {
      final sh = p.fragmentShader();
      sh.setFloat(0, size.width * dpr);
      sh.setFloat(1, size.height * dpr);
      sh.setFloat(2, radius * dpr);
      sh.setFloat(3, 12 * dpr); // عرض شريط الحرف
      sh.setFloat(4, 13 * dpr); // قوة الانزياح
      return ui.ImageFilter.shader(sh);
    } catch (_) {
      return null;
    }
  }
}

/// رقم التاب المختار، مشترك بين الشاشة الرئيسية وأي شاشة مفتوحة فوقها.
final ValueNotifier<int> gTab = ValueNotifier<int>(0);

/// عناصر التابات الخمسة.
List<GlassTabItem> appTabItems(AppState s) => [
  GlassTabItem(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: T('home_word'),
  ),
  GlassTabItem(
    icon: Icons.chat_bubble_outline_rounded,
    activeIcon: Icons.chat_bubble_rounded,
    label: T('chat_word'),
    badge: s.unreadTotal,
  ),
  GlassTabItem(
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book_rounded,
    label: T('ev_study'),
  ),
  GlassTabItem(
    icon: Icons.groups_2_outlined,
    activeIcon: Icons.groups_2_rounded,
    label: T('dayrati'),
  ),
  GlassTabItem(
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    label: T('profile'),
  ),
];

/// الشريط العايم زي ما هو في الرئيسية: بيتحط في أي شاشة، والضغط على تاب
/// بيرجّع للجذر ويغيّر التاب.
Widget floatingTabBar(BuildContext context) {
  final s = context.watch<AppState>();
  return GlassTabBar(
    index: gTab.value,
    onSelect: (i) {
      gTab.value = i;
      Navigator.of(context).popUntil((r) => r.isFirst);
    },
    items: appTabItems(s),
  );
}

/// أقل مساحة تتحط تحت أي لستة عشان آخر عنصر يقدر يطلع كامل فوق الشريط العايم.
const double kTabBarListPad = 128; // 104 بادينج الشريط + 24 هامش

/// شريط تابات زجاجي عايم فوق المحتوى، منقول من UITabBar بتاع iOS 26.
/// كل رقم هنا مأخوذ من uikitTabBar.ts في مكتبة astryx (packages/lab/src/TabBar).
class GlassTabBar extends StatefulWidget {
  final List<GlassTabItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// انكسار الحرف بالشيدر (افتراضيًا من kGlassRefraction).
  final bool refraction;

  // ---- من uikitTabBar.ts ----
  static const double barHeight = 62; // tabBar.barHeight
  static const double barInset = 21; // tabBar.barInset
  static const double itemHeight = 54; // tabBar.itemHeight
  static const double itemInset = 4; // tabBar.itemInset
  static const double iconSize = 28; // tabBar.iconSize
  static const double iconCenterY = 20; // tabBar.iconCenterY
  static const double labelSize = 10; // tabBar.labelSize
  static const double labelTop = 35; // tabBar.labelTop
  static const double naturalBase = 16; // tabBar.naturalWidth.base
  static const double naturalPerTab = 86; // tabBar.naturalWidth.perTab
  static const double itemPerSlot = 1.0659; // tabBar.itemWidth.perSlot
  static const double itemPerBar = 0.0436; // tabBar.itemWidth.perBar
  static const double itemOffset = -14.61; // tabBar.itemWidth.offset
  static const double badgeHeight = 15.5;
  static const double badgeFont = 10;
  static const double badgeOffsetX = 8;
  static const double badgeOffsetY = 3;

  /// المسافة المحجوزة تحت: ٦٢ ارتفاع + ٢١ هامش = ٨٣ (زي ملف الستوري).
  static const double totalHeight = 83;

  /// البادينج اللي محتوى الشاشة لازم يسيبها تحت عشان مفيش حاجة تستخبى ورا الشريط.
  static const double contentPad = 104;

  const GlassTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.refraction = kGlassRefraction,
  });

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    if (widget.refraction && !GlassRim.ready) {
      GlassRim.ensure().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  // ---- نوابض من uikitTabBar.ts ----
  static const double _travelR = 0.40, _travelD = 0.85; // lensTravel
  static const double _trackR = 0.15, _trackD = 1.00; // lensTrack
  static const double _settleR = 0.50, _settleD = 1.00; // lensSettle
  static const double _liftR = 0.25, _liftD = 1.00; // lift
  static const double _flexPressR = 0.314, _flexPressD = 0.625; // flexPress
  static const double _flexReleaseR = 0.36, _flexReleaseD = 0.60; // flexRelease
  static const double _splitMagnify = 1.06; // تكبير طبقة المحدد جوه العدسة
  static const double _flexScale = 1.0488; // flexScale
  static const double _edgeDimension = 10.5; // lensEdgeDimension
  static const double _rubberC = 0.55; // مطاطية UIKit
  static const double _dragSlop = 4;

  static double _omega(double response) => 2 * math.pi / response;

  late final _SpringSim _lens = _SpringSim(
    x: 0,
    omega: _omega(_travelR),
    zeta: _travelD,
  );
  late final _SpringSim _lift = _SpringSim(
    x: 0,
    omega: _omega(_liftR),
    zeta: _liftD,
  );
  late final _SpringSim _flex = _SpringSim(
    x: 1,
    omega: _omega(_flexPressR),
    zeta: _flexPressD,
  );
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;

  double _barW = 0;
  double _itemW = 0;
  List<double> _centres = const [];
  bool _rtl = true;
  bool _ready = false;
  int _fingers = 0;
  bool _dragging = false;
  bool _cancelled = false;
  double? _downU;

  bool get _reduce => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  void _aim(_SpringSim sp, double target, double response, double ratio) {
    sp.omega = _omega(response);
    sp.zeta = ratio;
    if (_reduce) {
      sp.jumpTo(target);
      return;
    }
    sp.target = target;
    _start();
  }

  void _start() {
    final tk = _ticker ??= createTicker(_onTick);
    if (tk.isActive) return;
    _lastTick = Duration.zero;
    tk.start();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 120
        : ((elapsed - _lastTick).inMicroseconds /
                  Duration.microsecondsPerSecond)
              .clamp(0.0, 1 / 30);
    _lastTick = elapsed;
    _lens.tick(dt);
    _lift.tick(dt);
    _flex.tick(dt);
    if (mounted) setState(() {});
    if (_lens.atRest && _lift.atRest && _flex.atRest) {
      _lens.v = 0;
      _lift.v = 0;
      _flex.v = 0;
      _ticker?.stop();
    }
  }

  double _centreOf(int i) => i < _centres.length ? _centres[i] : 0;

  int _nearest(double u) {
    if (_centres.isEmpty) return 0;
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < _centres.length; i++) {
      final d = (_centres[i] - u).abs();
      if (d < bestD - 1e-9) {
        best = i;
        bestD = d;
      }
    }
    return best;
  }

  double _rubber(double x, double d) {
    final ax = x.abs();
    return (1 - 1 / (ax * _rubberC / d + 1)) * d * x.sign;
  }

  double _lensTarget(double u) {
    if (_centres.isEmpty) return u;
    final lo = _centres.first;
    final hi = _centres.last;
    if (u < lo) return lo + _rubber(u - lo, _edgeDimension);
    if (u > hi) return hi + _rubber(u - hi, _edgeDimension);
    return u;
  }

  double _uOf(double dx) => _rtl ? _barW - dx : dx;

  void _press(double dx) {
    _downU = _uOf(dx);
    _dragging = false;
    _cancelled = false;
    _aim(_lens, _lensTarget(_downU!), _travelR, _travelD);
    _aim(_lift, 1, _liftR, _liftD);
    _aim(_flex, _flexScale, _flexPressR, _flexPressD);
  }

  void _drag(double dx) {
    final u = _uOf(dx);
    if (!_dragging && (u - _downU!).abs() > _dragSlop) _dragging = true;
    _aim(_lens, _lensTarget(u), _trackR, _trackD);
  }

  void _release(double dx, double dy) {
    final u = _uOf(dx);
    final off = dx < 0 || dx > _barW || dy < 0 || dy > GlassTabBar.barHeight;
    if (_cancelled || off) {
      _settleBack();
      return;
    }
    final idx = _nearest(u.clamp(0.0, _barW));
    _aim(_lens, _centreOf(idx), _settleR, _settleD);
    _aim(_lift, 0, _liftR, _liftD);
    _aim(_flex, 1, _flexReleaseR, _flexReleaseD);
    widget.onSelect(idx);
  }

  void _settleBack() {
    _cancelled = false;
    _aim(_lens, _centreOf(widget.index), _settleR, _settleD);
    _aim(_lift, 0, _liftR, _liftD);
    _aim(_flex, 1, _flexReleaseR, _flexReleaseD);
  }

  @override
  void didUpdateWidget(GlassTabBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && _ready) {
      _aim(_lens, _centreOf(widget.index), _travelR, _travelD);
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  /// ضباب + انكسار على الحرف لو الشيدر متاح، وإلا الضباب بس.
  ImageFilter _glassFilter(BuildContext context, double barW, double r) {
    final blur = ImageFilter.blur(sigmaX: 18, sigmaY: 18);
    if (!widget.refraction || !GlassRim.ready) return blur;
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 3.0;
    final rim = GlassRim.filter(
      size: Size(barW, GlassTabBar.barHeight),
      radius: r,
      dpr: dpr,
    );
    if (rim == null) return blur;
    return ImageFilter.compose(outer: rim, inner: blur);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final n = widget.items.length;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    // ارتفاع محجوز ثابت عشان الشريط يفضل ملزوق في تحت الشاشة مهما حصل
    return SizedBox(
      height: GlassTabBar.totalHeight,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          GlassTabBar.barInset,
          0,
          GlassTabBar.barInset,
          GlassTabBar.barInset,
        ),
        child: LayoutBuilder(
          builder: (ctx, cons) {
            final maxW = cons.maxWidth;
            final natural =
                GlassTabBar.naturalBase + GlassTabBar.naturalPerTab * n;
            final barW = math.min(natural, maxW);
            final itemW = math.min(
              GlassTabBar.itemPerSlot * barW / (n == 0 ? 1 : n) +
                  GlassTabBar.itemPerBar * barW +
                  GlassTabBar.itemOffset,
              barW - 2 * GlassTabBar.itemInset,
            );
            if ((barW - _barW).abs() > 0.5) {
              _barW = barW;
              _ready = false;
            }
            _itemW = itemW;
            final first = GlassTabBar.itemInset + itemW / 2;
            _centres = n <= 1
                ? [barW / 2]
                : List<double>.generate(
                    n,
                    (i) => first + (barW - 2 * first) * i / (n - 1),
                  );
            if (!_ready) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _lens.jumpTo(_centreOf(widget.index));
                setState(() => _ready = true);
              });
            }
            const r = GlassTabBar.barHeight / 2;
            return Center(
              child: SizedBox(
                width: barW,
                height: GlassTabBar.barHeight,
                child: Transform.scale(
                  scale: _flex.x,
                  child: Listener(
                    onPointerDown: (e) {
                      _fingers++;
                      if (_fingers > 1) {
                        _cancelled = true;
                        _settleBack();
                        return;
                      }
                      _press(e.localPosition.dx);
                    },
                    onPointerMove: (e) {
                      if (_fingers != 1) return;
                      _drag(e.localPosition.dx);
                    },
                    onPointerUp: (e) {
                      _fingers = math.max(0, _fingers - 1);
                      _release(e.localPosition.dx, e.localPosition.dy);
                    },
                    onPointerCancel: (e) {
                      _fingers = math.max(0, _fingers - 1);
                      _settleBack();
                    },
                    child: Builder(
                      builder: (ctx2) {
                        final lift = _lift.x.clamp(0.0, 1.0);
                        final lensU = _ready
                            ? _lens.x
                            : _centreOf(widget.index);
                        // عدسة أفقية: وقت السكون عرضها بعرض التاب بالظبط، فبتقعد جوّه
                        // الكبسولة بـ٤ من كل ناحية (٤ فوق و٤ تحت و٤ على الطرفين).
                        // مع الليفت بتكبر وبتاخد نسبة الحبّة، ووقتها مسموح تطلع بره.
                        // مواصفته: وهي مضغوطة أو مسحوبة الطول ١٫٣ من السكون (بيطلع
                        // فوق وتحت الكبسولة)، والعرض ١٫١ بالظبط وثابت طول السحب -
                        // مش بيتأثر بسرعة ولا مسافة السحب.
                        final lh = GlassTabBar.itemHeight * (1 + 0.30 * lift);
                        final lw = itemW * (1 + 0.10 * lift);
                        // عدسة "المحتوى المتقسم": بنرسم الصف مرتين - طبقة عادية
                        // (أيقونات outline وأسماء عادية) وطبقة محددة (أيقونات مليانة
                        // وأسماء عريضة). المحددة بتظهر جوه شكل العدسة بس ومكبّرة
                        // حوالين مركزها، والعادية بتتشال من جوه العدسة. القص بالبكسل،
                        // فأي أيقونة أو كلمة نصها جوه العدسة بيبان نصها متحدد.
                        // lensU محسوبة من جهة البداية (يمين في RTL)، والقص بيشتغل
                        // بإحداثيات من الشمال، فبنحوّل هنا.
                        final lensLeft = _rtl
                            ? (_barW - lensU - lw / 2)
                            : (lensU - lw / 2);
                        final lensRect = Rect.fromLTWH(
                          lensLeft,
                          GlassTabBar.itemInset -
                              (lh - GlassTabBar.itemHeight) / 2,
                          lw,
                          lh,
                        );
                        // حافة القص: مستطيل في السكون (عشان تاب الراحة يبان زي ما هو
                        // بالظبط من غير ما الحبّة تقص طرف الاسم)، وحبّة كاملة وهي مرفوعة.
                        final clipR = (lh / 2) * lift.clamp(0.0, 1.0);
                        final mag = 1 + (_splitMagnify - 1) * lift;
                        final lensC = lensRect.center;

                        // في الفاتح الشريط أبيض، فأسماء التابات لازم تكون غامقة عشان تبان.
                        final fgSel = dark
                            ? Colors.white
                            : const Color(0xFF1B2230);
                        final fgIdle = dark
                            ? Colors.white.withValues(alpha: 0.80)
                            : const Color(0xFF5C6675);
                        Widget cell(int i, bool sel) {
                          final fg = sel ? fgSel : fgIdle;
                          final sh = sel
                              ? null
                              : (dark
                                    ? const [
                                        Shadow(
                                          color: Color(0x59000000),
                                          blurRadius: 3,
                                          offset: Offset(0, 1),
                                        ),
                                      ]
                                    : null);
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              PositionedDirectional(
                                top:
                                    GlassTabBar.iconCenterY -
                                    GlassTabBar.iconSize / 2,
                                start: 0,
                                end: 0,
                                child: Center(
                                  child: Icon(
                                    sel
                                        ? widget.items[i].activeIcon
                                        : widget.items[i].icon,
                                    size: GlassTabBar.iconSize,
                                    color: fg,
                                    shadows: sh,
                                  ),
                                ),
                              ),
                              PositionedDirectional(
                                top: GlassTabBar.labelTop,
                                start: 0,
                                end: 0,
                                child: SizedBox(
                                  height: 12,
                                  child: DefaultTextStyle(
                                    style: DefaultTextStyle.of(context).style
                                        .copyWith(
                                          fontSize: GlassTabBar.labelSize,
                                          height: 12 / GlassTabBar.labelSize,
                                          color: fg,
                                          shadows: sh,
                                          fontWeight: sel
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                    child: Text(
                                      widget.items[i].label,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        // صف كامل بطبقة واحدة. اللمس والـsemantics على الطبقة العادية بس
                        // عشان مايبقاش فيه هدفين فوق بعض.
                        Widget row(bool sel, {bool semantic = false}) => Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (var i = 0; i < n; i++)
                              PositionedDirectional(
                                start: _centres[i] - itemW / 2,
                                top: GlassTabBar.itemInset,
                                width: itemW,
                                height: GlassTabBar.itemHeight,
                                child: semantic
                                    ? Semantics(
                                        selected: i == widget.index,
                                        button: true,
                                        label: widget.items[i].label,
                                        onTap: () => widget.onSelect(i),
                                        child: cell(i, sel),
                                      )
                                    : cell(i, sel),
                              ),
                          ],
                        );

                        final plate = PositionedDirectional(
                          start: lensU - lw / 2,
                          top:
                              GlassTabBar.itemInset -
                              (lh - GlassTabBar.itemHeight) / 2,
                          width: lw,
                          height: lh,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              key: const ValueKey('barLens'),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(lh / 2),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: dark
                                      ? [
                                          Colors.white.withValues(
                                            alpha: 0.15 + 0.06 * lift,
                                          ),
                                          Colors.white.withValues(
                                            alpha: 0.06 + 0.03 * lift,
                                          ),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.62),
                                          Colors.white.withValues(alpha: 0.36),
                                        ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.10 * lift,
                                    ),
                                    blurRadius: 26 * lift,
                                    offset: Offset(0, 3 * lift),
                                  ),
                                ],
                              ),
                              child: CustomPaint(
                                painter: _LensRimPainter(
                                  radius: lh / 2,
                                  dark: dark,
                                ),
                              ),
                            ),
                          ),
                        );
                        // الشارات في طبقة لوحدها فوق الاتنين، من غير قص ولا تكبير،
                        // عشان مايحصلش أي تقطيع ولا ازدواج للشارة وقت السحب.
                        final badgeLayer = Positioned.fill(
                          child: IgnorePointer(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < n; i++)
                                  if (widget.items[i].badge > 0)
                                    PositionedDirectional(
                                      start:
                                          _centres[i] +
                                          GlassTabBar.badgeOffsetX,
                                      top:
                                          GlassTabBar.itemInset +
                                          GlassTabBar.badgeOffsetY,
                                      child: CountBadge(
                                        count: widget.items[i].badge,
                                        height: GlassTabBar.badgeHeight,
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        );
                        final normalLayer = Positioned.fill(
                          child: ClipPath(
                            key: const ValueKey('barRowNormal'),
                            clipper: _LensOutsideClipper(lensRect, clipR),
                            child: row(false, semantic: true),
                          ),
                        );
                        final selectedLayer = Positioned.fill(
                          child: ClipPath(
                            key: const ValueKey('barRowSelected'),
                            clipper: _LensInsideClipper(lensRect, clipR),
                            child: Transform(
                              transform:
                                  Matrix4.translationValues(
                                    lensC.dx,
                                    lensC.dy,
                                    0,
                                  ) *
                                  Matrix4.diagonal3Values(mag, mag, 1) *
                                  Matrix4.translationValues(
                                    -lensC.dx,
                                    -lensC.dy,
                                    0,
                                  ),
                              child: row(true),
                            ),
                          ),
                        );
                        // الزجاج بيتقص على شكل الكبسولة، والعدسة بتترسم فوقه من غير قص عشان تقدر تطلع بره وقت السحب
                        // الظل بره الكبسولة بس، مفيش أي حاجة سودة بتترسم تحتها من جوه
                        final shadow = Positioned.fill(
                          child: CustomPaint(
                            key: const ValueKey('barShadow'),
                            painter: _OuterShadowPainter(radius: r, dark: dark),
                          ),
                        );
                        // في الوضع العادي: كبسولة مصمتة من غير ضباب. في الزجاج: زي ما هي.
                        final Widget glass = ValueListenableBuilder<bool>(
                          valueListenable: gGlass,
                          builder: (c, on, _) {
                            if (!on) {
                              return DecoratedBox(
                                key: const ValueKey('barCapsule'),
                                decoration: BoxDecoration(
                                  color: dark
                                      ? kCardDark
                                      : const Color(0xFFFDFBF5),
                                  borderRadius: BorderRadius.circular(r),
                                  border: Border.all(
                                    color: (dark ? Colors.white : Colors.black)
                                        .withValues(alpha: 0.08),
                                  ),
                                ),
                              );
                            }
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(r),
                              child: BackdropFilter(
                                filter: _glassFilter(context, barW, r),
                                child: DecoratedBox(
                                  key: const ValueKey('barCapsule'),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(
                                      alpha: dark ? 0.075 : 0.50,
                                    ),
                                  ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      DecoratedBox(
                                        key: const ValueKey('barSheen'),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: dark ? 0.10 : 0.34,
                                              ),
                                              Colors.white.withValues(
                                                alpha: 0.0,
                                              ),
                                            ],
                                            stops: const [0.0, 0.55],
                                          ),
                                        ),
                                      ),
                                      CustomPaint(
                                        painter: _GlassRimPainter(
                                          radius: r,
                                          dark: dark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            shadow,
                            Positioned.fill(child: glass),
                            plate,
                            normalLayer,
                            selectedLayer,
                            badgeLayer,
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// صف في صفحة «المزيد»: أيقونة + اسم + سهم، مع شارة اختيارية وحالة تعطيل.
class GlassMoreRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final bool enabled;
  final VoidCallback? onTap;
  const GlassMoreRow({
    super.key,
    required this.icon,
    required this.label,
    this.badge = 0,
    this.enabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dim = !enabled;
    final fg = dim ? Theme.of(context).hintColor.withValues(alpha: 0.45) : null;
    return Opacity(
      opacity: dim ? 0.45 : 1,
      child: InkWell(
        onTap: dim ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 14.5, color: fg)),
              ),
              if (badge > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: CountBadge(count: badge, height: 18),
                ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_left,
                size: 18,
                color: fg ?? Theme.of(context).hintColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// قص طبقة الصف المحددة على شكل العدسة بالظبط (نص الكلمة جوه يبان متحدد).
class _LensInsideClipper extends CustomClipper<Path> {
  final Rect rect;
  final double radius;
  const _LensInsideClipper(this.rect, this.radius);
  @override
  Path getClip(Size size) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  @override
  bool shouldReclip(covariant _LensInsideClipper old) =>
      old.rect != rect || old.radius != radius;
}

/// عكسها: كل حاجة بره العدسة، عشان الطبقة العادية تختفي من جوه العدسة.
class _LensOutsideClipper extends CustomClipper<Path> {
  final Rect rect;
  final double radius;
  const _LensOutsideClipper(this.rect, this.radius);
  @override
  Path getClip(Size size) {
    final p = Path()..fillType = PathFillType.evenOdd;
    p.addRect(
      Rect.fromLTWH(-size.width, -size.height, size.width * 3, size.height * 3),
    );
    p.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    return p;
  }

  @override
  bool shouldReclip(covariant _LensOutsideClipper old) =>
      old.rect != rect || old.radius != radius;
}

/// بلوكات بتقع وتتراكم — منقولة حرفيًا من مرجع UI Moments (MIT):
/// اللودر مربع، والبلوك left 32% وعرضه 36% وارتفاعه 18%، والحواف 12%
/// (بيضاوي: ١٢٪ من العرض أفقيًا و١٢٪ من الارتفاع رأسيًا)، والحرف السفلي على
/// ١٨٪ و٤٠٪ و٦٢٪. التاني والتالت بشفافية ٧٢٪ و٤٨٪. الدورة ٢٢٠٠ مللي،
/// تأخير ٠٪ و١٢٪ و٢٤٪، والإيزينج cubic-bezier(.5, 0, .3, 1).
/// لودر دايرة: مسار ثابت + قوس بيلف من غير نسبة تقدّم (indeterminate).
/// هندسة UI Moments «Download Ring»: بوكس ٣٢، نصف قطر ١٣، ستريك ٣، أطراف مدورة،
/// والقوس بيبدأ من فوق. اللفّة والطول بيتنفسوا مع بعض فمفيش لحظة القوس بيقف فيها،
/// والدورة ١.٢ ثانية بتلف على نفسها من غير قطع.
class DairaRing extends StatefulWidget {
  final double size;
  final Color color;
  const DairaRing({super.key, this.size = 34, this.color = Colors.white});
  @override
  State<DairaRing> createState() => _DairaRingState();
}

class _DairaRingState extends State<DairaRing>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 1200);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _period,
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          painter: DairaRingPainter(
            t: still ? 0.25 : _c.value,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

/// رسم الحلقة. t من ٠ لـ١ = دورة كاملة، وبترجع لنفس الشكل عند ١.
class DairaRingPainter extends CustomPainter {
  final double t;
  final Color color;
  DairaRingPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 3 / 32;
    final r = s * 13 / 32 - stroke / 2;
    final ctr = size.center(Offset.zero);
    canvas.drawCircle(
      ctr,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final turn = 2 * math.pi * (t + 0.12 * math.sin(2 * math.pi * t));
    final sweep =
        2 * math.pi * (0.26 + 0.30 * (0.5 - 0.5 * math.cos(2 * math.pi * t)));
    canvas.drawArc(
      Rect.fromCircle(center: ctr, radius: r),
      -math.pi / 2 + turn,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(DairaRingPainter o) => o.t != t || o.color != color;
}

class StackBlocks extends StatefulWidget {
  final double size;
  final Color color;
  const StackBlocks({super.key, this.size = 34, this.color = Colors.white});
  @override
  State<StackBlocks> createState() => _StackBlocksState();
}

class _StackBlocksState extends State<StackBlocks>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 2200);
  static const _ease = Cubic(0.5, 0.0, 0.3, 1.0);
  static const _delays = [0.0, 0.12, 0.24];
  static const _bottoms = [0.18, 0.40, 0.62];
  static const _alphas = [1.0, 0.72, 0.48];
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _period,
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.size, h = widget.size;
    final bw = w * 0.36, bh = h * 0.18;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    Widget block(double dx, double dy, double sx, double sy, double op) =>
        Transform.translate(
          offset: Offset(dx, dy),
          child: Opacity(
            opacity: op.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..scale(sx, sy),
              child: Container(
                width: bw,
                height: bh,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.all(
                    Radius.elliptical(bw * 0.12, bh * 0.12),
                  ),
                ),
              ),
            ),
          ),
        );

    Widget buildBlocks(double t) => Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < 3; i++)
          Positioned(
            left: w * 0.32,
            bottom: _bottoms[i] * h,
            child: Builder(
              builder: (_) {
                if (still) return block(0, 0, 1, 1, _alphas[i]);
                final p = ((t - _delays[i]) % 1.0 + 1.0) % 1.0;
                double dx = 0, dy = 0, sx = 1, sy = 1;
                var op = _alphas[i];
                if (p <= 0.22) {
                  final e = _ease.transform((p / 0.22).clamp(0.0, 1.0));
                  dy = -1.2 * bh * (1 - e);
                  sx = 1 + 0.08 * e;
                  sy = 1 - 0.14 * e;
                  op = _alphas[i] * _ease.transform((p / 0.10).clamp(0.0, 1.0));
                } else if (p <= 0.30) {
                  final e = _ease.transform(
                    ((p - 0.22) / 0.08).clamp(0.0, 1.0),
                  );
                  sx = 1.08 - 0.08 * e;
                  sy = 0.86 + 0.14 * e;
                } else if (p <= 0.66) {
                  // ثابتة في مكانها
                } else if (p <= 0.86) {
                  final e = _ease.transform(
                    ((p - 0.66) / 0.20).clamp(0.0, 1.0),
                  );
                  dx = 1.6 * bw * e;
                  op = _alphas[i] * (1 - e);
                } else {
                  dx = 1.6 * bw;
                  op = 0;
                }
                return block(dx, dy, sx, sy, op);
              },
            ),
          ),
      ],
    );

    return SizedBox(
      width: w,
      height: h,
      child: still
          ? buildBlocks(0)
          : AnimatedBuilder(
              animation: _c,
              builder: (context, _) => buildBlocks(_c.value),
            ),
    );
  }
}

/// شاشة الانتظار الكاملة: خلفية التطبيق + رينج دايرة في النص (نفس اللودر
/// اللي في كل شاشات الانتظار، من `DairaRing`).
/// مابتظهرش غير لو الانتظار عدّى ٤٠٠ مللي، فالتجميل السريع مابيرمش لودر.
class LoadingScreen extends StatefulWidget {
  final double size;
  const LoadingScreen({super.key, this.size = 72});
  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  Timer? _t;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: _show
            ? DairaLoader(
                size: widget.size,
                color: light ? const Color(0xFF14181F) : Colors.white,
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

/// حجم الملف بشكل مقروء: ٨٤٠ كيلو، ٢.٣ ميجا.
String fileSizeText(num? bytes) {
  final b = (bytes ?? 0).toDouble();
  if (b < 1024) return '${b.toInt()} ${T('w_bytes')}';
  if (b < 1024 * 1024) return '${(b / 1024).round()} ${T('w_kb')}';
  return '${(b / (1024 * 1024)).toStringAsFixed(1)} ${T('w_mb')}';
}

/// زرار تنزيل الملف زي الريفيرنس بالظبط: بيل «تنزيل» بيتحوّل لدايرا صغيرة
/// فيها رينج بروجرس بيمتلي، ولما يخلص بيبقى أخضر وعلامة صح، وبعد ١٧٠٠ms يرجع.
class DownloadPill extends StatefulWidget {
  const DownloadPill({super.key, required this.onDownload, this.label = ''});
  final Future<void> Function() onDownload;
  final String label;
  @override
  State<DownloadPill> createState() => _DownloadPillState();
}

class _DownloadPillState extends State<DownloadPill>
    with TickerProviderStateMixin {
  String get _label => widget.label.isEmpty ? T('w_download') : widget.label;
  static const _spring = Cubic(.3, 1.45, .5, 1);
  static const _ease = Cubic(.16, 1, .3, 1);
  static const _idleW = 78.0, _busyW = 30.0, _h = 30.0;
  static const _ringLen = 52.8, _checkLen = 13.0;

  String _state = 'idle'; // idle | loading | done
  double _p = 0;
  bool _got = false;
  int _gen = 0;
  Ticker? _tick;
  Duration _prev = Duration.zero;
  final _rnd = math.Random();
  late final AnimationController _checkAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  Timer? _reset;

  @override
  void dispose() {
    _tick?.dispose();
    _checkAnim.dispose();
    _reset?.cancel();
    super.dispose();
  }

  void _tap() {
    if (_state == 'loading') {
      _gen++;
      _tick?.dispose();
      _tick = null;
      setState(() {
        _state = 'idle';
        _p = 0;
      });
      return;
    }
    if (_state == 'done') return;
    final gen = ++_gen;
    setState(() {
      _state = 'loading';
      _p = 0;
      _got = false;
    });
    _prev = Duration.zero;
    _tick?.dispose();
    _tick = createTicker(_onTick)..start();
    widget
        .onDownload()
        .then((_) {
          if (gen == _gen) _got = true;
        })
        .catchError((_) {
          if (gen != _gen || !mounted) return;
          _tick?.dispose();
          _tick = null;
          setState(() {
            _state = 'idle';
            _p = 0;
          });
        });
  }

  void _onTick(Duration d) {
    final steps = ((d - _prev).inMicroseconds / 16666).round().clamp(1, 4);
    _prev = d;
    var p = _p;
    for (var i = 0; i < steps; i++) {
      p += p > .8 ? .006 : .004 + _rnd.nextDouble() * .016;
    }
    if (!_got) p = math.min(p, .97);
    p = math.min(p, 1.0);
    if (p >= 1 && _got) {
      _tick?.dispose();
      _tick = null;
      setState(() {
        _p = 1;
        _state = 'done';
      });
      _checkAnim.forward(from: 0);
      _reset?.cancel();
      _reset = Timer(const Duration(milliseconds: 1700), () {
        if (!mounted) return;
        _checkAnim.value = 0;
        setState(() {
          _state = 'idle';
          _p = 0;
        });
      });
      return;
    }
    setState(() => _p = p);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final busy = _state != 'idle';
    final done = _state == 'done';
    final bg = done
        ? kSlate
        : (dark
              ? Colors.white.withValues(alpha: .07)
              : Colors.black.withValues(alpha: .05));
    final fg = done ? kFabInk : (dark ? Colors.white : const Color(0xFF111318));
    final line = done
        ? kSlate
        : (dark
              ? Colors.white.withValues(alpha: .10)
              : Colors.black.withValues(alpha: .08));
    return Semantics(
      button: true,
      label: done ? T('w_file_saved') : _label,
      child: GestureDetector(
        onTap: _tap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: _spring,
          height: _h,
          width: busy ? _busyW : _idleW,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(_h / 2),
            border: Border.all(color: line),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_h / 2),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedOpacity(
                  opacity: busy ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: OverflowBox(
                    maxWidth: _idleW - 4,
                    maxHeight: _h,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download_rounded, size: 13, color: fg),
                        const SizedBox(width: 5),
                        Text(
                          _label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_state == 'loading')
                  CustomPaint(
                    size: const Size(22, 22),
                    painter: _RingPainter(_p, line, kSlate),
                  ),
                if (done)
                  AnimatedBuilder(
                    animation: _checkAnim,
                    builder: (_, __) => CustomPaint(
                      size: const Size(15, 15),
                      painter: _CheckPainter(
                        _checkAnim.value,
                        fg,
                        _checkLen,
                        _ease,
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
}

/// الرينج: تراك ثابت + قوس بيكبر مع النسبة، من فوق (زي rotate(-90deg) في الريفيرنس).
class _RingPainter extends CustomPainter {
  _RingPainter(this.p, this.track, this.bar);
  final double p;
  final Color track, bar;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const r = 8.4;
    final t = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = track;
    canvas.drawCircle(c, r, t);
    final b = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = bar;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * p.clamp(0.0, 1.0),
      false,
      b,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.p != p || old.bar != bar || old.track != track;
}

/// علامة الصح بتترسم بالتدريج (dash offset زي الريفيرنس).
class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.color, this.len, this.curve);
  final double t;
  final Color color;
  final double len;
  final Curve curve;
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20.0;
    final path = Path()
      ..moveTo(4.5 * s, 10.5 * s)
      ..lineTo(8 * s, 14 * s)
      ..lineTo(15.5 * s, 6 * s);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final v = curve.transform(t.clamp(0.0, 1.0));
    if (v <= 0) return;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * v), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color;
}

/// كارت الملف جوه فقاعة الرسالة: مربع الامتداد، اسم الملف، الحجم، وزرار التنزيل.
class FileBlock extends StatelessWidget {
  const FileBlock({
    super.key,
    required this.name,
    required this.bytes,
    required this.onDownload,
    this.mine = false,
    this.label = '',
  });
  final String name;
  final num? bytes;
  final Future<void> Function() onDownload;
  final bool mine;
  final String label;

  static const _docs = {
    'pdf': Icons.picture_as_pdf_rounded,
    'doc': Icons.description_rounded,
    'docx': Icons.description_rounded,
    'xls': Icons.table_chart_rounded,
    'xlsx': Icons.table_chart_rounded,
    'ppt': Icons.slideshow_rounded,
    'pptx': Icons.slideshow_rounded,
    'zip': Icons.folder_zip_rounded,
    'rar': Icons.folder_zip_rounded,
    'mp3': Icons.audiotrack_rounded,
    'wav': Icons.audiotrack_rounded,
    'mp4': Icons.movie_rounded,
    'mov': Icons.movie_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final dot = name.lastIndexOf('.');
    final ext = dot > 0 ? name.substring(dot + 1).toLowerCase() : '';
    final base = dot > 0 ? name.substring(0, dot) : name;
    final icon = _docs[ext];
    final fg = mine
        ? Colors.white
        : (Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87);
    final sub = mine
        ? Colors.white.withValues(alpha: .75)
        : Theme.of(context).hintColor;
    final tint = mine ? Colors.white : kSlate;
    // سطر واحد: مربع الامتداد + الاسم والحجم + زرار التنزيل جنبهم،
    // عشان البيل تبقى قد رسالة عادية تقريبًا.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 15, color: tint)
                  : Text(
                      ext.toUpperCase(),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: ext.length > 3 ? 7 : 8.5,
                        fontWeight: FontWeight.w800,
                        color: tint,
                        letterSpacing: .3,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  base,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        fileSizeText(bytes),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5, color: sub),
                      ),
                    ),
                    if (ext.isNotEmpty) ...[
                      Text(' · ', style: TextStyle(fontSize: 9.5, color: sub)),
                      Text(
                        ext.toUpperCase(),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: sub,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // مكان الزرار ثابت بعرضه الكامل، فالاسم مايتحركش وهو بيتحوّل دايرا.
          SizedBox(
            width: 78,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DownloadPill(onDownload: onDownload, label: label),
            ),
          ),
        ],
      ),
    );
  }
}
