import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'widgets.dart';

/// وضع المظهر: زجاج (الجديد) أو عادي (زي الأول بالظبط).
/// التطبيق كله بيقرا من هنا، ومفيش أي شاشة بتحتفظ بنسخة من الستايل.
final ValueNotifier<bool> gGlass = ValueNotifier<bool>(true);

/// هل الشاشة في الوضع الفاتح؟ الزجاج في الفاتح أبيض لامع بحد غامق رفيع،
/// وفي الغامق تعبئة بيضاء شفافة بحد أبيض.
bool glassLight(BuildContext c) => Theme.of(c).brightness == Brightness.light;

/// كل أرقام وألوان الزجاج في مكان واحد.
class GlassStyle {
  const GlassStyle._();

  static const double cardRadius = 22;
  static const double tileRadius = 18;
  static const double pillRadius = 99;

  /// الشكل المختار: زجاج أبيض. تعبئة بيضاء عالية، إطار ١ بكسل، وضباب هادي.
  static const double fill = 0.90;
  static const double fillLite = 0.80;

  /// ضباب خفيف للعناصر العائمة والحوارات والشيتس.
  static const double blurSigma = 8;

  /// الحبر فوق الزجاج الأبيض: نص غامق، وثانوي رمادي.
  static const Color onGlass = Color(0xFF14171F);
  static const Color onGlassSoft = Color(0xFF5A6472);

  static const Color glowGreen = Color(0xFF2FA98A);
  static const Color glowGold = Color(0xFFC9A063);

  static Color get white => Colors.white;
}

/// هالات خلفية كبيرة (أخضر وذهبي) عشان الزجاج يبان عليه حاجة.
/// بتترسم ورا المحتوى، ومابتاخدش أي لمس.
class GlassGlows extends StatelessWidget {
  final double intensity;
  const GlassGlows({super.key, this.intensity = 1});

  Widget _glow(double size, Color c, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              c.withValues(alpha: alpha),
              c.withValues(alpha: alpha * 0.45),
              c.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        if (!glass) return const SizedBox.shrink();
        return IgnorePointer(
          child: ClipRect(
            child: Stack(children: [
              // ذهبي فوق ناحية اليمين
              Positioned(top: -200, right: -180, child: _glow(560, GlassStyle.glowGold, 0.15 * intensity)),
              // أخضر كبير تحت
              Positioned(bottom: -330, left: -220, child: _glow(820, GlassStyle.glowGreen, 0.17 * intensity)),
              // أخضر خفيف في النص
              Positioned(top: 210, left: -300, child: _glow(640, GlassStyle.glowGreen, 0.075 * intensity)),
            ]),
          ),
        );
      },
    );
  }
}

/// إطار رفيع ١ بكسل بتدرّج: أفتح فوق وبيهدى تحت.
class GlassRimPainter extends CustomPainter {
  final double radius;
  final Color? tint;
  final double width;
  final bool dark;
  const GlassRimPainter({required this.radius, this.tint, this.width = 1, this.dark = true});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(width / 2), Radius.circular(radius));
    final base = tint ?? (dark ? Colors.white : Colors.black);
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark
          ? [
              base.withValues(alpha: 0.34),
              Colors.white.withValues(alpha: 0.07),
              Colors.white.withValues(alpha: 0.12),
            ]
          : [
              base.withValues(alpha: 0.10),
              Colors.black.withValues(alpha: 0.055),
              Colors.black.withValues(alpha: 0.08),
            ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(rect);
    canvas.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = width..shader = shader);
  }

  @override
  bool shouldRepaint(covariant GlassRimPainter old) => old.radius != radius || old.tint != tint || old.width != width;
}

/// كارت الزجاج اللي كل الشاشات بتستخدمه: تعبئة بيضاء ٦٪، إطار ١ بكسل،
/// نفس الحواف المدورة، ومن غير أي blur (عشان السكرول يفضل ناعم).
/// في الوضع العادي بيرجع نفس الكارت القديم بالظبط.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double fill;
  final Color? tint;
  final VoidCallback? onTap;
  final bool rim;
  final Color? normalColor;
  const GlassCard({
    super.key,
    required this.child,
    this.radius = GlassStyle.cardRadius,
    this.padding,
    this.fill = GlassStyle.fill,
    this.tint,
    this.onTap,
    this.rim = true,
    this.normalColor,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        final light = glassLight(c);
        final body = Container(
          decoration: glass
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.30), blurRadius: 18, offset: const Offset(0, 8)),
                  ],
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: light ? 0.94 : fill + 0.03),
                      Colors.white.withValues(alpha: light ? 0.82 : fill - 0.08),
                    ],
                  ),
                )
              : BoxDecoration(
                  color: normalColor ?? cardColorOf(c),
                  borderRadius: BorderRadius.circular(radius),
                ),
          // الإطار بيترسم على الحرف الخارجي بالظبط، والحشو جواه
          child: glass
              ? GlassInk(child: rim
                  ? CustomPaint(
                      painter: GlassRimPainter(radius: radius, tint: tint, dark: true),
                      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
                    )
                  : Padding(padding: padding ?? EdgeInsets.zero, child: child))
              : Padding(padding: padding ?? EdgeInsets.zero, child: child),
        );
        if (onTap == null) return body;
        return InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: body);
      },
    );
  }
}

/// حاوية بضباب حقيقي (BackdropFilter) للعناصر العائمة بس:
/// أزرار الهيدر، زر المساعد، الشيتس. نفس زجاج الشريط السفلي.
class GlassBlur extends StatelessWidget {
  final Widget child;
  final double radius;
  final double sigma;
  final double fill;
  final Color? tint;
  final Color? normalColor;
  final EdgeInsetsGeometry? padding;
  const GlassBlur({
    super.key,
    required this.child,
    this.radius = GlassStyle.pillRadius,
    this.sigma = GlassStyle.blurSigma,
    this.fill = GlassStyle.fill,
    this.tint,
    this.normalColor,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        final light = glassLight(c);
        if (!glass) {
          return Container(
            decoration: BoxDecoration(color: normalColor ?? cardColorOf(c), borderRadius: BorderRadius.circular(radius)),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: light ? 0.92 : fill),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 7))],
              ),
              child: GlassInk(
                child: CustomPaint(
                  painter: GlassRimPainter(radius: radius, tint: tint, dark: true),
                  child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// خلفية شاشة الزجاج: قاعدة غامقة + الهالات.
class GlassBackground extends StatelessWidget {
  final Widget child;
  final double intensity;
  const GlassBackground({super.key, required this.child, this.intensity = 1});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        // في الوضع العادي مفيش أي خلفية زيادة: الشاشة زي الأول بالظبط
        if (!glass) return child;
        final light = glassLight(c);
        return Stack(fit: StackFit.expand, children: [
          ColoredBox(color: light ? const Color(0xFFF7F4EC) : const Color(0xFF070B0D)),
          GlassGlows(intensity: light ? intensity * 0.55 : intensity),
          child,
        ]);
      },
    );
  }
}

/// بيلف مجموعة صفوف في كارت زجاج في وضع الزجاج، وبيسيبها زي ما هي في العادي.
class GlassGroup extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const GlassGroup({super.key, required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) => glass
          ? GlassCard(padding: padding, child: child)
          : Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}

/// ديكوريشن كارت زجاج موحّد: نفس التعبئة + إطار ١ بكسل فاتح من بره.
/// بيتستخدم في أي كارت عامل بـ Container بدل GlassCard.
BoxDecoration glassCardDecoration(BuildContext context, double radius, {double fill = GlassStyle.fill, Color? normal}) {
  if (!gGlass.value) {
    return BoxDecoration(
      color: normal ?? (Theme.of(context).brightness == Brightness.dark ? kCardDark : Colors.white),
      borderRadius: BorderRadius.circular(radius),
    );
  }
  final light = Theme.of(context).brightness == Brightness.light;
  return BoxDecoration(
    color: Colors.white.withValues(alpha: light ? 0.92 : fill),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1),
    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8))],
  );
}

/// زجاج الحوارات والشيتس: نفس شدة الزجاج المختارة، على أي محتوى جواه.
class GlassPane extends StatelessWidget {
  final Widget child;
  final double radius;
  const GlassPane({super.key, required this.child, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        if (!glass) return child;
        final light = glassLight(c);
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: GlassStyle.blurSigma, sigmaY: GlassStyle.blurSigma),
            child: Container(
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: light ? 0.94 : GlassStyle.fill)),
              child: GlassInk(child: CustomPaint(painter: GlassRimPainter(radius: radius, dark: true), child: child)),
            ),
          ),
        );
      },
    );
  }
}

/// بديل showDialog: نفس الحوار بس على زجاج. في الوضع العادي هو هو الحوار القديم.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (c) => GlassPane(child: builder(c)),
  );
}

/// بديل showModalBottomSheet: نفس الشيت بس على زجاج، والقوس العلوي نفسه.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool showDragHandle = false,
  bool useSafeArea = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool opaque = false,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  final glass = gGlass.value;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: glass ? Colors.transparent : backgroundColor,
    shape: glass ? null : shape,
    elevation: 0,
    // بعض الشيتس بتجيب خلفيتها بنفسها (opaque) فمابنحطلهاش زجاج تاني
    builder: (c) => opaque
        ? builder(c)
        : GlassPane(radius: 26, child: SizedBox(width: double.infinity, child: builder(c))),
  );
}

/// الحبر جوه أي سطح زجاج: نص غامق وأيقونات غامقة، عشان يبان على الأبيض.
/// بره الأسطح (على خلفية الصفحة الغامقة) النص بيفضل فاتح زي ما هو.
class GlassInk extends StatelessWidget {
  final Widget child;
  const GlassInk({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.copyWith(
      brightness: Brightness.light,
      textTheme: t.textTheme.apply(bodyColor: GlassStyle.onGlass, displayColor: GlassStyle.onGlass),
      primaryTextTheme: t.primaryTextTheme.apply(bodyColor: GlassStyle.onGlass, displayColor: GlassStyle.onGlass),
      iconTheme: t.iconTheme.copyWith(color: GlassStyle.onGlass),
      hintColor: GlassStyle.onGlassSoft,
      dividerColor: GlassStyle.onGlass.withValues(alpha: 0.12),
      colorScheme: t.colorScheme.copyWith(
        brightness: Brightness.light,
        onSurface: GlassStyle.onGlass,
        surface: Colors.white,
        primary: GlassStyle.onGlass,
        onPrimary: Colors.white,
        secondary: GlassStyle.onGlassSoft,
      ),
    );
    return Theme(
      data: dark,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: GlassStyle.onGlass, fontFamily: kAppFont, fontFamilyFallback: ['Noto Sans Arabic']),
        child: IconTheme.merge(data: const IconThemeData(color: GlassStyle.onGlass), child: child),
      ),
    );
  }
}
