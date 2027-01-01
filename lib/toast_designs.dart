import 'package:flutter/material.dart';
import 'widgets.dart';

/// ستايل رسايل الأسفل (تم الحفظ، اتنسخ، الأخطاء).
/// 0 = الشكل الحالي، و1/2/3 = تصاميم معاينة للاختيار.
int kToastStyle = 1; // الكبسولة هي الافتراضي في كل رسايل التطبيق

/// شكل علامة الصح في الكبسولة: 1 = صح عادية، 2 = صح تقيلة بذيل أطول.
int kCheckShape = 1;

/// مسافة الرسالة فوق الشريط العايم: عمرها ما تغطّيه.
double toastBottom(BuildContext c) =>
    MediaQuery.of(c).padding.bottom + GlassTabBar.totalHeight + 14;

/// لون الرسالة: إنديجو (نفس لون التطبيق) للنجاح والمعلومة، وأحمر للخطأ. مفيش أخضر.
const kToastAccent = Color(0xFF7C93E8);

/// جسم الرسالة حسب الستايل المختار.
class ToastDesign extends StatelessWidget {
  final int style;
  final String message;
  final ToastKind kind;
  final VoidCallback? onClose;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ToastDesign({
    super.key,
    required this.style,
    required this.message,
    required this.kind,
    this.onClose,
    this.actionLabel,
    this.onAction,
  });

  Color _accent(BuildContext c) => switch (kind) {
        ToastKind.error => kDanger,
        _ => Theme.of(c).brightness == Brightness.dark ? kToastAccent : const Color(0xFF4C5BD4),
      };

  IconData _icon() => switch (kind) {
        ToastKind.done => Icons.check_rounded,
        ToastKind.error => Icons.close_rounded,
        ToastKind.info => Icons.info_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case 1:
        return _pill(context);
      case 2:
        return _card(context);
      default:
        return _strip(context);
    }
  }

  // ١) كبسولة في النص: تعبئة ناعمة وظل بس، من غير أي إطار أو حرف باين.
  Widget _pill(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final a = _accent(context);
    final bg = dark ? const Color(0xFF151B25) : Colors.white;
    final fg = dark ? const Color(0xFFEDF1F7) : const Color(0xFF14171F);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x73000000) : const Color(0x24000000),
            blurRadius: dark ? 20 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        // علامة الصح لوحدها، من غير أي دايرا وراها.
        if (kind == ToastKind.done)
          _CheckMark(shape: kCheckShape, color: a)
        else
          Icon(_icon(), size: 15, color: a),
        const SizedBox(width: 7),
        Flexible(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, height: 1.4, color: fg, fontWeight: FontWeight.w600))),
        if (actionLabel != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () { onAction?.call(); onClose?.call(); },
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(actionLabel!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: a))),
          ),
        ],
      ]),
    );
  }

  // ٢) كارت بعرض الشاشة: أيقونة في مربع، نص، و× للإغلاق، وشريط وقت بيروح لوحده.
  Widget _card(BuildContext context) {
    final a = _accent(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF121722),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09), width: 0.9),
        boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 20, offset: Offset(0, 10))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(children: [
            Container(width: 30, height: 30,
                decoration: BoxDecoration(color: a.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(9)),
                child: Icon(_icon(), size: 17, color: a)),
            const SizedBox(width: 10),
            Expanded(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFFEDF1F7), fontWeight: FontWeight.w600))),
            if (actionLabel != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () { onAction?.call(); onClose?.call(); },
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(actionLabel!, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: a))),
              )
            else
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: Padding(padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded, size: 16, color: Theme.of(context).hintColor)),
              ),
          ]),
        ),
        // مؤشر الوقت: بيقصر على مدة الرسالة نفسها (٢ عادي / ٣ للخطأ)
        SizedBox(height: 2.5, child: _Countdown(accent: a, duration: toastHoldFor(kind))),
      ]),
    );
  }

  // ٣) شريط بشريط لون جانبي: حواف أقل، نص أعرض، و× صغيرة في الطرف.
  Widget _strip(BuildContext context) {
    final a = _accent(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0E1319),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 3.5, color: a),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              child: Row(children: [
                Icon(_icon(), size: 16, color: a),
                const SizedBox(width: 8),
                Expanded(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFFEDF1F7), fontWeight: FontWeight.w700))),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: Padding(padding: const EdgeInsets.all(3),
                      child: Icon(Icons.close_rounded, size: 15, color: Theme.of(context).hintColor)),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// شريط بيروح من الآخر للأول على مدى مدة الرسالة.
class _Countdown extends StatefulWidget {
  final Color accent;
  final Duration duration;
  const _Countdown({required this.accent, required this.duration});
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)..forward();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FractionallySizedBox(
            widthFactor: (1 - _c.value).clamp(0.0, 1.0),
            child: Container(color: widget.accent.withValues(alpha: 0.85)),
          ),
        ),
      );
}


/// علامة الصح: شكلين للاختيار بينهم، الاتنين من غير دايرا.
class _CheckMark extends StatelessWidget {
  final int shape;
  final Color color;
  const _CheckMark({required this.shape, required this.color});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(shape == 2 ? 20 : 18, shape == 2 ? 20 : 18),
        painter: _CheckPainter(color: color, bold: shape == 2),
      );
}

class _CheckPainter extends CustomPainter {
  final Color color;
  final bool bold;
  _CheckPainter({required this.color, required this.bold});
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = bold ? 3.0 : 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = s.width, h = s.height;
    final path = Path();
    if (bold) {
      // صح منحنية: الذيل الطويل بيتقوّس لأعلى بدل ما يكون خط مستقيم
      path.moveTo(w * 0.08, h * 0.50);
      path.lineTo(w * 0.36, h * 0.84);
      path.quadraticBezierTo(w * 0.74, h * 0.44, w * 0.96, h * 0.10);
    } else {
      // صح عادية
      path.moveTo(w * 0.18, h * 0.52);
      path.lineTo(w * 0.42, h * 0.76);
      path.lineTo(w * 0.84, h * 0.26);
    }
    c.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color || old.bold != bold;
}
