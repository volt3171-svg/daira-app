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

  /// الشدة المختارة: زجاج خفيف. تعبئة بيضاء ٥٪، إطار ١ بكسل، وضباب هادي.
  static const double fill = 0.05;
  static const double fillLite = 0.04;

  /// ضباب خفيف للعناصر العائمة والحوارات والشيتس.
  static const double blurSigma = 8;

  static const Color glowGreen = Color(0xFF3B5BDB);
  static const Color glowGold = Color(0xFFC9A063);

  static Color get white => Colors.white;
}

/// هالات خلفية كبيرة (أخضر وذهبي) عشان الزجاج يبان عليه حاجة.
/// بتترسم ورا المحتوى، ومابتاخدش أي لمس.
/// عدد الشيتات الزجاجية المفتوحة دلوقتي. الهالات اللي في خلفية التطبيق
/// بتتشال وهي مفتوحة، عشان تبان شفافة زي شيتات التطبيق من غير توهج وراها.
final ValueNotifier<int> gSheetOpen = ValueNotifier<int>(0);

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
    return ValueListenableBuilder<int>(
      valueListenable: gSheetOpen,
      builder: (c, open, __) => AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: open > 0 ? 0 : 1,
        child: _glows(),
      ),
    );
  }

  Widget _glows() => ValueListenableBuilder<bool>(
      valueListenable: gGlass,
      builder: (c, glass, _) {
        if (!glass) return const SizedBox.shrink();
        return IgnorePointer(
          child: ClipRect(
            child: Stack(
              children: [
                // ذهبي فوق ناحية اليمين
                Positioned(
                  top: -200,
                  right: -180,
                  child: _glow(560, GlassStyle.glowGold, 0.15 * intensity),
                ),
                // أخضر كبير تحت
                Positioned(
                  bottom: -330,
                  left: -220,
                  child: _glow(820, GlassStyle.glowGreen, 0.17 * intensity),
                ),
                // أخضر خفيف في النص
                Positioned(
                  top: 210,
                  left: -300,
                  child: _glow(640, GlassStyle.glowGreen, 0.075 * intensity),
                ),
              ],
            ),
          ),
        );
      },
    );
}

/// إطار رفيع ١ بكسل بتدرّج: أفتح فوق وبيهدى تحت.
class GlassRimPainter extends CustomPainter {
  final double radius;
  final Color? tint;
  final double width;
  final bool dark;
  const GlassRimPainter({
    required this.radius,
    this.tint,
    this.width = 1,
    this.dark = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      rect.deflate(width / 2),
      Radius.circular(radius),
    );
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
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant GlassRimPainter old) =>
      old.radius != radius || old.tint != tint || old.width != width;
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
                  // في الغامق: سكريم غامق خفيف تحت التعبئة البيضاء عشان الكارت
                  // يفضل أغمق من الهالة اللي وراه. في الفاتح: كارت أبيض لامع.
                  color: light ? null : Colors.black.withValues(alpha: 0.12),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: light
                        ? [
                            Colors.white.withValues(alpha: 0.88),
                            Colors.white.withValues(alpha: 0.68),
                          ]
                        : [
                            Colors.white.withValues(alpha: fill + 0.015),
                            Colors.white.withValues(alpha: fill * 0.55),
                          ],
                  ),
                )
              : BoxDecoration(
                  color: normalColor ?? cardColorOf(c),
                  borderRadius: BorderRadius.circular(radius),
                ),
          // الإطار بيترسم على الحرف الخارجي بالظبط، والحشو جواه
          child: glass && rim
              ? CustomPaint(
                  painter: GlassRimPainter(
                    radius: radius,
                    tint: glass ? (tint == null ? null : Colors.white) : tint,
                    dark: !light,
                  ),
                  child: Padding(
                    padding: padding ?? EdgeInsets.zero,
                    child: child,
                  ),
                )
              : Padding(padding: padding ?? EdgeInsets.zero, child: child),
        );
        if (onTap == null) return body;
        return InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: body,
        );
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
    this.fill = 0.075,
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
            decoration: BoxDecoration(
              color: normalColor ?? cardColorOf(c),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: light ? 0.82 : fill),
              ),
              child: CustomPaint(
                painter: GlassRimPainter(
                  radius: radius,
                  tint: tint,
                  dark: !light,
                ),
                child: Padding(
                  padding: padding ?? EdgeInsets.zero,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// خلفية التطبيق في الوضع الداكن: تدرّج سادة واحد من فوق لتحت (الخيار المختار).
/// مفيش دواير ولا خطوط ولا هالات — أي شاشة عايزة خلفية التطبيق تستخدم ده.
const kAppBgGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF161B26), Color(0xFF0D1117)],
);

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
        // الوضع الداكن: تدرّج سادة من فوق لتحت، من غير أي دواير أو خطوط أو هالات.
        // الوضع الفاتح زي ما هو بالظبط.
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: light ? const Color(0xFFF7F4EC) : null,
                gradient: light ? null : kAppBgGradient,
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}

/// بيلف مجموعة صفوف في كارت زجاج في وضع الزجاج، وبيسيبها زي ما هي في العادي.
class GlassGroup extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const GlassGroup({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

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
BoxDecoration glassCardDecoration(
  BuildContext context,
  double radius, {
  double fill = GlassStyle.fill,
  Color? normal,
}) {
  if (!gGlass.value) {
    return BoxDecoration(
      color:
          normal ??
          (Theme.of(context).brightness == Brightness.dark
              ? kCardDark
              : Colors.white),
      borderRadius: BorderRadius.circular(radius),
    );
  }
  final light = Theme.of(context).brightness == Brightness.light;
  if (light) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.black.withValues(alpha: 0.07), width: 1),
    );
  }
  return BoxDecoration(
    color: Colors.white.withValues(alpha: fill),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 1),
  );
}

/// زجاج الحوارات والشيتس: نفس شدة الزجاج المختارة، على أي محتوى جواه.
class GlassPane extends StatelessWidget {
  final Widget child;
  final double radius;

  /// تعبئة أقوى شوية لما الزجاج محتاج يبان كارت (زي الحوارات).
  final double? fill;

  /// لون صريح تحت الزجاج: الشيت بيبقى نفس الزجاج بالظبط بس من غير ما يبان
  /// اللي وراه (هالات/توهج). بيستخدمه الشيت اللي لازم يبقى سطح مقفول.
  final Color? base;

  /// الحد الزجاجي اللي بيترسم على الحرف. الحوارات بتترسم من غيره.
  final bool rim;
  const GlassPane({
    super.key,
    required this.child,
    this.radius = 22,
    this.fill,
    this.base,
    this.rim = true,
  });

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
            filter: ui.ImageFilter.blur(
              sigmaX: GlassStyle.blurSigma,
              sigmaY: GlassStyle.blurSigma,
            ),
            child: Container(
              decoration: BoxDecoration(
                // مع base: السطح بلون صريح بالظبط زي ما هو (من غير طبقة بيضاء
                // فوقه) عشان اللون النهائي يبقى نفس لون شيتات التطبيق بالمليمتر.
                color: base ??
                    Colors.white.withValues(
                      alpha: light ? 0.82 : (fill ?? GlassStyle.fill),
                    ),
              ),
              child: rim
                  ? CustomPaint(
                      painter: GlassRimPainter(radius: radius, dark: !light),
                      child: child,
                    )
                  : child,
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
    builder: (c) => Dialog(
      // الحوار بيتقاس على محتواه ويتوسّط الشاشة (من غير Dialog الـroute بيدي
      // مقاسات الشاشة كلها فالكارت بيتمدد ويبقى مفيش شكل كارت خالص).
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 34, vertical: 24),
      // Material بيورّث ستايل نص سليم؛ من غيره النص بيورث ستايل الـOverlay
      // الافتراضي اللي جواه TextDecoration.underline (الخط الدهبي اللي كان تحت العنوان).
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: Theme.of(c).brightness == Brightness.dark
                        ? .5
                        : .16,
                  ),
                  blurRadius: 34,
                  spreadRadius: -6,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            // الحوار من غير حد أبيض، وتعبئة أخف عشان يبان غامق مش لامع.
            child: GlassPane(radius: 22, fill: .07, rim: false, child: builder(c)),
          ),
        ),
      ),
    ),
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
  Color? base,
}) {
  final glass = gGlass.value;
  // لو الشيت بيرسم خلفيته بنفسه (لون أو شكل)، هو اللي مالك السطح: مفيش زجاج
  // تاني حواليه ولا مقبض برّه، عشان مايبقاش فيه كارت جوه كارت.
  final ownsSurface =
      opaque ||
      shape != null ||
      (backgroundColor != null && backgroundColor != Colors.transparent);
  gSheetOpen.value = gSheetOpen.value + 1;
  final fut = showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    // المقبض بيترسم جوه الكارت بإيدينا (تحت)، مش بتاع الـframework اللي بيقع برّه.
    showDragHandle: !ownsSurface && !glass ? showDragHandle : false,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: ownsSurface
        ? backgroundColor
        : (glass ? Colors.transparent : backgroundColor),
    shape: ownsSurface ? shape : (glass ? null : shape),
    elevation: 0,
    builder: (c) {
      final content = builder(c);
      if (ownsSurface || !glass) return content;
      return GlassPane(
        radius: 26,
        base: base,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              content,
            ],
          ),
        ),
      );
    },
  );
  return fut.whenComplete(() {
    gSheetOpen.value = (gSheetOpen.value - 1).clamp(0, 99);
  });
}

/// شيت «ذروة» زي فيسبوك: بيفتح على جزء من الشاشة من تحت، واللي وراه (البوست)
/// بيفضل ظاهر ومقروء من غير تعتيم ولا تغطية. بيتسحب لفوق فيكبر لآخر الشاشة
/// ويرجع تحت. السحب بيتدار من DraggableScrollableSheet نفسه.
Future<T?> showGlassPeekSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext, ScrollController) builder,
  double initial = 0.58,
  double min = 0.34,
  double max = 0.92,
  bool dismissible = true,
}) {
  gSheetOpen.value = gSheetOpen.value + 1;
  final fut = showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    // مفيش تعتيم ومفيش سطح من الـframework: السطح هو زجاج التطبيق بإيدينا.
    barrierColor: Colors.transparent,
    backgroundColor: Colors.transparent,
    elevation: 0,
    enableDrag: false,
    isDismissible: dismissible,
    builder: (c) {
      final t = Theme.of(c);
      final kb = MediaQuery.viewInsetsOf(c).bottom;
      return Padding(
        // الكيبورد بيفتح: الشيت بيطلع فوقه فحقل الكتابة بيفضل باين كامل.
        padding: EdgeInsets.only(bottom: kb),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: initial,
          minChildSize: min,
          maxChildSize: max,
          snap: true,
          snapSizes: <double>[initial, max],
          builder: (c2, controller) => GlassPane(
            radius: 26,
            child: Column(
              children: [
                const SizedBox(height: 8),
                // مقبض السحب: نفس ستايل شيتات التطبيق، بلون بيبان في الفاتح والغامق.
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.hintColor.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(child: builder(c2, controller)),
              ],
            ),
          ),
        ),
      );
    },
  );
  return fut.whenComplete(() {
    gSheetOpen.value = (gSheetOpen.value - 1).clamp(0, 99);
  });
}

/// شيت على قد محتواه: الارتفاع بيتظبط على المحتوى نفسه (مش نسبة من الشاشة)،
/// وبحد أقصى maxFraction — ولو المحتوى أكبر من كده بيتعمل سكرول جواه.
/// بيتقفل بالسحب لتحت أو بالضغط برة (مفيش زرار X).
Future<T?> showGlassFitSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxFraction = .62,
  bool dismissible = true,
}) {
  gSheetOpen.value = gSheetOpen.value + 1;
  final fut = showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    barrierColor: Colors.transparent,
    backgroundColor: Colors.transparent,
    elevation: 0,
    enableDrag: true,
    isDismissible: dismissible,
    builder: (c) {
      final t = Theme.of(c);
      final kb = MediaQuery.viewInsetsOf(c).bottom;
      final h = MediaQuery.sizeOf(c).height;
      return Padding(
        padding: EdgeInsets.only(bottom: kb),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: (h - kb) * maxFraction),
          child: GlassPane(
            radius: 26,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.hintColor.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Flexible(child: builder(c)),
              ],
            ),
          ),
        ),
      );
    },
  );
  return fut.whenComplete(() {
    gSheetOpen.value = (gSheetOpen.value - 1).clamp(0, 99);
  });
}

/// فلتر الزجاج: ضباب ٢٤ (Flutter مابيدعمش saturate جوه ImageFilter، فالضباب لوحده).
ui.ImageFilter glassFilter({double sigma = 24}) => ui.ImageFilter.blur(
  sigmaX: sigma,
  sigmaY: sigma,
  tileMode: ui.TileMode.clamp,
);

/// خلفية زجاجية: قص + BackdropFilter + تعبئة بيضاء متدرجة وحد رفيع.
Widget glassSurface({
  required Widget child,
  double radius = 22,
  double blur = 24,
  bool light = false,
  double fillTop = 0.26,
  double fillBottom = 0.08,
}) => ClipRRect(
  borderRadius: BorderRadius.circular(radius),
  child: BackdropFilter(
    filter: glassFilter(sigma: blur),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: light
              ? [
                  Colors.white.withValues(alpha: 0.80),
                  Colors.white.withValues(alpha: 0.55),
                ]
              : [
                  Colors.white.withValues(alpha: fillTop),
                  Colors.white.withValues(alpha: fillBottom),
                ],
        ),
        border: Border.all(
          color: light
              ? Colors.black.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: child,
    ),
  ),
);

/// دايرا زجاج شفافة لزرار (٤٢×٤٢ زي الريفيرنس). الزرار نفسه بيتحط جواها.
/// شكل شاشة المحادثة: false = الشكل العادي (زي ٢٠٨)، true = شات الزجاج.
/// الزجاج في باقي التطبيق شغال عادي؛ ده للشات بس. نسخة الشات الزجاجية كاملة
/// محفوظة في تاج v209 في الريبو، فترجيعها = نسخ الملف من التاج + قلب الراية.
const bool kGlassChat = false;

Widget glassCircle({
  required Widget child,
  double size = 42,
  bool light = false,
  double blur = 18,
}) => SizedBox(
  width: size,
  height: size,
  child: ClipOval(
    child: BackdropFilter(
      filter: glassFilter(sigma: blur),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: light
              ? Colors.white.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.14),
          border: Border.all(
            color: light
                ? Colors.black.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
        child: Center(child: child),
      ),
    ),
  ),
);
