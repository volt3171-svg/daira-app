import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:provider/provider.dart';
import 'api.dart';
import 'strings.dart';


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
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final v = View.of(context);
    final size = v.physicalSize / v.devicePixelRatio;
    if (_w == size.width && _h == size.height) return;
    _w = size.width; _h = size.height;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.markNeedsPaint();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

const kPrimary = Color(0xFF1FA37B);
const kMint = Color(0xFF1FA37B);
const kPink = Color(0xFFE0A63C);
const kDanger = Color(0xFFE5484D);
const kInk = Color(0xFFF4FBF7);

/// شكل أيقونة المساعد بره الشات: 1 مربعات، 2 جيلي.
const int kAssistantAvatar = 2;
const kCream = Color(0xFFF5EFE2);
const kAmber = Color(0xFF9DB4D9);
const kPaidGold = Color(0xFFE3B872);
const kMintText = Color(0xFF4FD1A5);
const kCardDark = Color(0xFF1B2030);
const kBgDark = Color(0xFF0E1119);
const kBgSteps = [Color(0xFFF7F4EC), Color(0xFF0E1119), Color(0xFF06080D)];
const kCardSteps = [Color(0xFFFFFFFF), Color(0xFF1B2030), Color(0xFF12151E)];

/// لون الكروت في الثيم الحالي.
Color cardColorOf(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? kCardDark : Colors.white;


/// كل صفحة بتترسم فوق خلفية التطبيق، ونفس حركة الانتقال الأصلية من غير أي تغيير.
class _BgTransition extends PageTransitionsBuilder {
  final PageTransitionsBuilder base;
  const _BgTransition(this.base);
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      base.buildTransitions<T>(route, context, animation, secondaryAnimation, AppBackground(soften: route.isFirst ? 0 : kBgSoften, child: child));
}

PageTransitionsTheme _bgTransitions() {
  final d = const PageTransitionsTheme().builders;
  return PageTransitionsTheme(builders: {
    for (final e in d.entries) e.key: _BgTransition(e.value),
  });
}

ThemeData buildTheme(Brightness b, {int step = 2}) {
  final dark = b == Brightness.dark;
  final i = step < 0 ? 0 : (step > 2 ? 2 : step);
  final bg = dark ? kBgSteps[i] : kBgSteps[0];
  final card = dark ? kCardSteps[i] : kCardSteps[0];
  final scheme = ColorScheme.fromSeed(seedColor: kPrimary, brightness: b).copyWith(
    primary: kPrimary, onPrimary: kInk, secondary: kMintText,
    secondaryContainer: kPrimary, onSecondaryContainer: kInk,
    surface: bg,
    onSurface: dark ? kCream : const Color(0xFF14171F),
  );
  return ThemeData(
    useMaterial3: true, fontFamily: 'Noto Sans', fontFamilyFallback: const ['Noto Sans Arabic'], colorScheme: scheme, scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: _bgTransitions(),
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: dark ? kCream : const Color(0xFF14171F))),
    cardTheme: CardThemeData(color: card, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    // ستايل واحد لكل حقول الكتابة في التطبيق: حواف مدورة، تعبئة ناعمة، ومفيش
    // إطار أبيض صارخ. وقت التركيز بيظهر إطار رفيع مينت بنفس السماكة فمفيش قفزة.
    inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7),
        hintStyle: TextStyle(color: dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280), fontSize: 14),
        labelStyle: TextStyle(color: dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280), fontSize: 13.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: kMintText.withValues(alpha: 0.55), width: 1.4)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: kPink, width: 1.2)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: kPink, width: 1.4)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        // اللابل بيفضل مكانه: مفيش لابل بيطير لفوق وقت الكتابة
        floatingLabelBehavior: FloatingLabelBehavior.never),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), backgroundColor: kPrimary, foregroundColor: kInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF14161F) : Colors.white,
        indicatorColor: kPrimary, height: 68, elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
            size: 22, color: st.contains(WidgetState.selected) ? kInk : (dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280)))),
        labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
            color: st.contains(WidgetState.selected) ? kMintText : (dark ? const Color(0xFF8A93A6) : const Color(0xFF6B7280))))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: kPrimary, foregroundColor: kInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    dividerColor: dark ? const Color(0xFF272B39) : const Color(0xFFE6E4F0),
    snackBarTheme: SnackBarThemeData(backgroundColor: dark ? const Color(0xFF232733) : const Color(0xFF2A2E38),
        contentTextStyle: const TextStyle(color: Color(0xFFE9ECF3), fontSize: 13, height: 1.3,
            fontFamily: 'Noto Sans', fontFamilyFallback: <String>['Noto Sans Arabic']),
        behavior: SnackBarBehavior.floating, elevation: 0, insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
  );
}

class Avatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;
  const Avatar({super.key, this.photo, required this.name, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final colors = [kPrimary, kMint, kPink, const Color(0xFFFFB020), const Color(0xFF3B9BFF)];
    final c = colors[(name.isEmpty ? 0 : name.runes.first) % colors.length];
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    final fallback = Container(width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [c, c.withOpacity(0.6)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Text(initial, style: TextStyle(color: Colors.white, fontSize: size * 0.42, fontWeight: FontWeight.w800)));
    if (photo == null) return fallback;
    return ClipOval(child: SignedImage(bucket: 'avatars', path: photo!, width: size, height: size, cacheWidth: (size * 3).toInt(), fallback: fallback));
  }
}

void toast(BuildContext c, String m, {ToastKind kind = ToastKind.info}) => showToast(c, m, kind: kind);

/// الساعة 12/12 في كل التطبيق. بالعربي ص/م، وبالإنجليزي AM/PM.
String hm12(int hour, int minute, {bool arabicDigits = false}) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  final ap = hour < 12 ? T('am') : T('pm');
  return arabicDigits ? '${arNum(h)}:${arNum(mm)} $ap' : '$h:$mm $ap';
}

/// أي وقت جاي من السيرفر أو من عمود وقت: ISO أو HH:mm:ss، ويرجع بساعة 12.
/// حقل وقت بشكل 12 ساعة: بيعرض «6:00 م» وبيفتح اختيار ساعة ودقيقة ص/م.
class Time12Field extends StatelessWidget {
  const Time12Field({super.key, required this.label, required this.value, required this.onChanged});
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
    final ok = await showDialog<String>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) {
      Widget chip(String txt, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.all(4),
        child: InkWell(borderRadius: BorderRadius.circular(12), onTap: tap,
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
              color: on ? kPrimary : Colors.transparent,
              border: Border.all(color: on ? kPrimary : Theme.of(c).dividerColor)),
            child: Text(txt, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: on ? Colors.white : null)))));
      return AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 32),
        contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
        title: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(alignment: WrapAlignment.center, children: [for (var i = 1; i <= 12; i++) chip('$i', h12 == i, () => setD(() => h12 = i))]),
          const SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.center, children: [for (final mm in const [0, 15, 30, 45]) chip(mm.toString().padLeft(2, '0'), m == mm, () => setD(() => m = mm))]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            chip(s.lang == 'ar' ? 'ص' : 'AM', !pm, () => setD(() => pm = false)),
            const SizedBox(width: 10),
            chip(s.lang == 'ar' ? 'م' : 'PM', pm, () => setD(() => pm = true)),
          ]),
        ])),
        actionsPadding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        actions: [SizedBox(width: double.infinity, height: 48, child: FilledButton(
          onPressed: () => Navigator.pop(c, 'ok'),
          child: Text(s.t('save'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900))))],
      );
    }));
    if (ok != 'ok') return;
    final h24 = pm ? (h12 % 12) + 12 : (h12 % 12);
    onChanged('${h24.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _pick(context),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.dividerColor), color: t.cardTheme.color?.withValues(alpha: 0.35)),
        child: Row(children: [
          Icon(Icons.schedule_rounded, size: 18, color: t.hintColor),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: t.hintColor)),
            const SizedBox(height: 3),
            Text(clock12(value), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
          ])),
          Icon(Icons.expand_more_rounded, color: t.hintColor),
        ])));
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
  if (!full && d.year == now.year && d.month == now.month && d.day == now.day) return hm;
  return '${two(d.day)}/${two(d.month)}${full ? '/${d.year}' : ''} $hm';
}

Future<bool> confirmDialog(BuildContext c, AppState s, String text) async =>
    await showDialog<bool>(context: c, builder: (_) => AlertDialog(content: Text(text), actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
      TextButton(onPressed: () => Navigator.pop(c, true), child: Text(s.t('ok'))),
    ])) ?? false;

/// Report any user, message or group with a reason.
Future<void> reportDialog(BuildContext c, AppState s, String type, Object id) async {
  final ctrl = TextEditingController();
  final title = {'user': 'report_user', 'message': 'report_msg', 'group': 'report_group'}[type]!;
  final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(
    title: Text(s.t(title)),
    content: TextField(controller: ctrl, maxLines: 3, maxLength: 500, decoration: InputDecoration(hintText: s.t('report_reason'))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
      FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(90, 44)), onPressed: () => Navigator.pop(c, true), child: Text(s.t('report'))),
    ]));
  if (ok != true) return;
  if (ctrl.text.trim().length < 3) { if (c.mounted) toast(c, s.t('reason_required'), kind: ToastKind.error); return; }
  try {
    await s.api.rpc('create_report', {'p_type': type, 'p_id': '$id', 'p_reason': ctrl.text.trim()});
    if (c.mounted) toast(c, s.t('report_sent'), kind: ToastKind.done);
  } catch (e) { if (c.mounted) toast(c, s.err(e), kind: ToastKind.error); }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 64, color: kPrimary.withOpacity(0.6)), const SizedBox(height: 14),
    Text(text, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 15)),
  ])));
}

/// الصورة الكبيرة: حلقة كريمي رفيعة حوالين الصورة، ونقطة دهبي برّا الحلقة فوق يمين.
class DairaAvatar extends StatelessWidget {
  final String? photo;
  final String name;
  final double size;
  const DairaAvatar({super.key, this.photo, required this.name, this.size = 95});
  @override
  Widget build(BuildContext context) {
    // الحلقة لازقة في الصورة: فاصل صغير واحد حواليها على نفس المسافة في كل الاتجاهات،
    // والنقطة بتقعد في نص سماكة الحلقة بالظبط (نصها جوّه ونصها برّه).
    const stroke = 2.5;
    final gap = math.max(2.0, size * 0.03);
    final midR = size / 2 + gap + stroke / 2;
    final dotR = math.max(5.0, size * 0.055);
    final box = 2 * (midR + dotR) + 4;
    return SizedBox(width: box, height: box, child: Stack(alignment: Alignment.center, children: [
      Positioned.fill(child: CustomPaint(painter: _DairaRingPainter(midR: midR, dotR: dotR, stroke: stroke))),
      Avatar(photo: photo, name: name, size: size),
    ]));
  }
}

class _DairaRingPainter extends CustomPainter {
  final double midR;
  final double dotR;
  final double stroke;
  _DairaRingPainter({required this.midR, required this.dotR, this.stroke = 2.5});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    // الحلقة بتقف عند النقطة الصفرا وبتكمّل بعدها، والفجوة حواليها متساوية.
    final half = math.asin(math.min(1.0, dotR / midR)) + 0.06;
    canvas.drawArc(Rect.fromCircle(center: c, radius: midR), -math.pi / 4 + half, 2 * math.pi - 2 * half, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round..color = kCream);
    const d = 0.7071;
    canvas.drawCircle(c + Offset(midR * d, -midR * d), dotR, Paint()..color = kPink);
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
  const DairaNavItem({required this.icon, required this.selectedIcon, required this.label, this.badge = 0});
}

class DairaNavBar extends StatefulWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<DairaNavItem> items;
  const DairaNavBar({super.key, required this.index, required this.onSelect, required this.items});

  static const double height = 66;

  /// شكل البيضة النعناع اللي ورا الأيقونة المختارة: أعرض من إنها عالية.
  static const double pillW = 44;
  static const double pillH = 32;

  /// مكانها فوق: الأيقونة المختارة في نص صندوقها (38) + مسافة 2 فوق، فمركزها 21.
  static const double pillTop = 21 - pillH / 2;

  @override
  State<DairaNavBar> createState() => _DairaNavBarState();
}

class _DairaNavBarState extends State<DairaNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 300), value: 1);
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

  double get _cur => _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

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
      child: SafeArea(top: false, child: SizedBox(
        height: DairaNavBar.height,
        child: LayoutBuilder(builder: (c, cons) {
          final slot = cons.maxWidth / widget.items.length;
          // دايرة صغيرة حوالين الأيقونة المختارة بس.
          final pillW = DairaNavBar.pillW;
          return AnimatedBuilder(
            animation: _c,
            builder: (c, _) {
              final x = slot * _cur + (slot - pillW) / 2;
              return Stack(children: [
                Positioned(
                  left: rtl ? null : x,
                  right: rtl ? x : null,
                  top: DairaNavBar.pillTop,
                  width: pillW,
                  height: DairaNavBar.pillH,
                  child: Container(decoration: BoxDecoration(color: kMintText, borderRadius: BorderRadius.circular(DairaNavBar.pillH / 2))),
                ),
                Row(children: [
                  for (var i = 0; i < widget.items.length; i++)
                    Expanded(child: _item(context, i, dark, idle)),
                ]),
              ]);
            },
          );
        }),
      )),
    );
  }

  Widget _item(BuildContext c, int i, bool dark, Color idle) {
    final sel = i == widget.index;
    final it = widget.items[i];
    Widget icon = Icon(sel ? it.selectedIcon : it.icon, size: 24, color: sel ? const Color(0xFF0B0E13) : idle);
    if (it.badge > 0) icon = Badge(label: Text(arNum(it.badge)), child: icon);
    return InkWell(
      onTap: () => widget.onSelect(i),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: SizedBox(
        height: DairaNavBar.height,
        child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
          AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.only(top: sel ? 2 : 8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: SizedBox(key: ValueKey<bool>(sel), height: 38, child: Center(child: icon)),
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
                      child: Text(it.label, maxLines: 1, style: const TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w800, color: kMintText)),
                    )
                  : const SizedBox(width: 1, height: 0),
            ),
          ),
        ]),
      ),
    );
  }
}

class SignedImage extends StatefulWidget {
  final String bucket, path;
  final double? width, height;
  final int? cacheWidth;
  final Widget? fallback;
  final BoxFit fit;
  /// للاختبارات والصور التوضيحية بس: لو اتحط، بيترسم من غير شبكة.
  static Widget Function(String path, BoxFit fit)? debugBuilder;
  const SignedImage({super.key, required this.bucket, required this.path, this.width, this.height, this.cacheWidth, this.fallback, this.fit = BoxFit.cover});
  @override
  State<SignedImage> createState() => _SignedImageState();
}

class _SignedImageState extends State<SignedImage> {
  Future<String?>? f;
  @override
  void initState() { super.initState(); f = context.read<AppState>().api.signedUrl(widget.bucket, widget.path); }
  @override
  void didUpdateWidget(SignedImage o) {
    super.didUpdateWidget(o);
    if (o.path != widget.path) f = context.read<AppState>().api.signedUrl(widget.bucket, widget.path);
  }
  @override
  Widget build(BuildContext context) {
    final dbg = SignedImage.debugBuilder;
    if (dbg != null) return dbg(widget.path, widget.fit);
    return FutureBuilder<String?>(future: f, builder: (_, snap) {
      final fb = widget.fallback ?? SizedBox(width: widget.width, height: widget.height);
      if (!snap.hasData || snap.data == null) return fb;
      return Image.network(snap.data!, width: widget.width, height: widget.height, fit: widget.fit, cacheWidth: widget.cacheWidth, errorBuilder: (_, __, ___) => fb);
    });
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

class AiMark extends StatelessWidget {
  final double size;
  const AiMark({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _AiMarkPainter()));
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
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 0.28)), Paint()..color = kCardDark);
    const half = 0.42;
    canvas.drawArc(Rect.fromCircle(center: c, radius: s * 0.30), -math.pi / 4 + half, 2 * math.pi - 2 * half, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = s * 0.075..strokeCap = StrokeCap.round..color = kCream);
    _star(canvas, c, s * 0.13, s * 0.045, kPink);
    _star(canvas, Offset(s * 0.70, s * 0.27), s * 0.065, s * 0.022, kMint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// علامة «مساعد دايرة» وهي بتتحرك. نفس شكل الأفاتار بالحرف: حلقة كريمي مفتوحة
/// (نص قطر ٠٫٣٣ وسمك ٠٫٠٥٢٥ من المقاس، وفتحة ٥٢ درجة)، نجمة دهبي مجوّفة في
/// النص، ولمعة مينت فوق يمين. الحلقة بتلف حوالين النجمة، والنجمة بتتنفس،
/// واللمعة بتلمع. الحركة مستمرة عشان الشكل مايبقاش واقف زي صورة.
class LiveMark extends StatefulWidget {
  final double size;
  final bool dark;   // خلفية غامقة مدورة زي الأفاتار
  final bool fast;   // أسرع وهي مستنية رد
  const LiveMark({super.key, this.size = 42, this.dark = false, this.fast = false});
  @override
  State<LiveMark> createState() => _LiveMarkState();
}

class _LiveMarkState extends State<LiveMark> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: _dur)..repeat();
  Duration get _dur => Duration(milliseconds: widget.fast ? 1500 : 4200);
  @override
  void didUpdateWidget(covariant LiveMark old) {
    super.didUpdateWidget(old);
    if (old.fast != widget.fast) {
      c.duration = _dur;
      c.repeat();
    }
  }
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size, height: widget.size,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => CustomPaint(painter: _LiveMarkPainter(c.value, dark: widget.dark)),
        ),
      );
}

class _LiveMarkPainter extends CustomPainter {
  final double t;
  final bool dark;
  _LiveMarkPainter(this.t, {required this.dark});

  static const _gold = Color(0xFFE8B96B);
  static const _mint = Color(0xFF5ECCA9);
  static const _bg = Color(0xFF1B2230);

  /// نجمة مجوّفة بأربع روس: النص عند r، وضهر النص بيتقوّس لجوّه لحد waist.
  void _sparkle(Canvas canvas, Offset c, double r, double waist, Color color) {
    final p = Path();
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final pt = c + Offset(r * math.cos(a), r * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      final mid = a + math.pi / 4;
      final ctrl = c + Offset(waist * math.cos(mid), waist * math.sin(mid));
      final next = c + Offset(r * math.cos(a + math.pi / 2), r * math.sin(a + math.pi / 2));
      p.quadraticBezierTo(ctrl.dx, ctrl.dy, next.dx, next.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    if (dark) canvas.drawCircle(c, s / 2, Paint()..color = _bg);
    final gap = math.pi * 52 / 180;
    final turn = t * 2 * math.pi;
    final start = -math.pi / 4 + gap / 2 + turn;
    canvas.drawArc(Rect.fromCircle(center: c, radius: s * 0.330), start, 2 * math.pi - gap, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = s * 0.0525..strokeCap = StrokeCap.round..color = kCream);
    final breath = 1 + 0.035 * math.sin(turn);
    _sparkle(canvas, c, s * 0.178 * breath, s * 0.052 * breath, _gold);
    // اللمعة قاعدة في فتحة الحلقة، فبتلف معاها عشان الشكل يفضل زي اللوجو
    final shine = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(turn));
    final ma = -math.pi / 4 + turn;
    _sparkle(canvas, c + Offset(s * 0.351 * math.cos(ma), s * 0.351 * math.sin(ma)),
        s * 0.061, s * 0.018, _mint.withValues(alpha: shine));
  }

  @override
  bool shouldRepaint(covariant _LiveMarkPainter old) => old.t != t || old.dark != dark;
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
    final a = accent ?? kMintText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: a.withValues(alpha: 0.35)),
        ),
        child: Row(children: [
          Container(
            width: 26, height: 26,
            decoration: BoxDecoration(color: a.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: Icon(icon, size: 15, color: a),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 12, height: 1.5))),
          const SizedBox(width: 8),
          if (onAction != null)
            FilledButton(
              onPressed: busy ? null : onAction,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: busy
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(actionLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, size: 17),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            color: Theme.of(context).hintColor,
          ),
        ]),
      ),
    );
  }
}

enum ToastKind { info, done, error }

/// كل رسائل الأسفل (تم الحفظ، اتنسخ، أخطاء) بتفضل ظاهرة المدة دي، من مكان واحد.
const Duration kToastHold = Duration(seconds: 2);

void showToast(BuildContext context, String message, {ToastKind kind = ToastKind.info, String? actionLabel, VoidCallback? onAction}) {
  final text = message.trim();
  if (text.isEmpty) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _ToastHost(
        message: text,
        kind: kind,
        actionLabel: actionLabel,
        onAction: onAction,
        onDone: () { if (entry.mounted) entry.remove(); },
      ));
  overlay.insert(entry);
}

class _ToastHost extends StatefulWidget {
  const _ToastHost({required this.message, required this.kind, required this.onDone, this.actionLabel, this.onAction});
  final String? actionLabel;
  final VoidCallback? onAction;
  final String message;
  final ToastKind kind;
  final VoidCallback onDone;
  @override
  State<_ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<_ToastHost> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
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
  void dispose() { _timer?.cancel(); _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final accent = switch (widget.kind) {
      ToastKind.done => kMintText,
      ToastKind.error => kDanger,
      ToastKind.info => Theme.of(context).hintColor,
    };
    final icon = switch (widget.kind) {
      ToastKind.done => Icons.check_rounded,
      ToastKind.error => Icons.close_rounded,
      ToastKind.info => Icons.info_outline_rounded,
    };
    final bottom = MediaQuery.of(context).padding.bottom + 26;
    return Positioned(
      left: 18, right: 18, bottom: bottom,
      child: FadeTransition(
        opacity: _c,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
              .animate(CurvedAnimation(parent: _c, curve: Curves.easeOut)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              color: Colors.transparent,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 330),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121A17),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                      boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
                        child: Icon(icon, size: 15, color: accent),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: Text(widget.message, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFFE9F1EE)))),
                      if (widget.actionLabel != null) ...[
                        const SizedBox(width: 10),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () { widget.onAction?.call(); _timer?.cancel(); _close(); },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(widget.actionLabel!, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kMintText)),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
    return Stack(children: [
      Positioned.fill(child: ColoredBox(color: const Color(0xFF111620).withValues(alpha: kBgSoften))),
      Positioned.fill(child: child),
    ]);
  }
}

class AppBackground extends StatelessWidget {
  final Widget child;
  /// 0 = الخلفية كاملة. أكبر من 0 = طبقة غامقة خفيفة فوقها عشان النص يبان أكتر.
  final double soften;
  const AppBackground({super.key, required this.child, this.soften = 0});
  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return ColoredBox(color: Theme.of(context).colorScheme.surface, child: child);
    return Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _AppBgPainter()))),
      if (soften > 0) Positioned.fill(child: ColoredBox(color: const Color(0xFF111620).withValues(alpha: soften))),
      Positioned.fill(child: child),
    ]);
  }
}

class _AppBgPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF111620));
    void glow(Offset o, double r, Color col) => c.drawCircle(o, r, Paint()..shader = RadialGradient(colors: [col, Colors.transparent]).createShader(Rect.fromCircle(center: o, radius: r)));
    glow(Offset(w * 0.14, h * 0.10), w * 0.75, const Color(0xFFC8A464).withValues(alpha: 0.13));
    glow(Offset(w * 0.90, h * 0.88), w * 0.85, const Color(0xFF1FA37B).withValues(alpha: 0.14));
    final ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Colors.white.withValues(alpha: 0.07);
    final o = Offset(w * 0.80, h * 0.14);
    for (final r in [w * 0.19, w * 0.29, w * 0.40]) {
      c.drawCircle(o, r, ring);
    }
    c.drawCircle(Offset(o.dx + w * 0.147, o.dy - w * 0.0825), 4.5, Paint()..color = const Color(0xFFC8A464).withValues(alpha: 0.75));
    final box = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Colors.white.withValues(alpha: 0.05);
    final b = Offset(w * 0.13, h * 0.92);
    c.drawCircle(b, w * 0.28, box);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-20, h * 0.85, w * 0.17, w * 0.28), const Radius.circular(6)), box);
    void star(Offset p, double r, Color col) {
      final path = Path()
        ..moveTo(p.dx, p.dy - r)..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r)..close();
      c.drawPath(path, Paint()..color = col);
    }
    const teal = Color(0xFF3FB59B), gold = Color(0xFFC8A464);
    star(Offset(w * 0.11, h * 0.30), 8, teal.withValues(alpha: 0.5));
    star(Offset(w * 0.86, h * 0.42), 6, gold.withValues(alpha: 0.4));
    star(Offset(w * 0.19, h * 0.56), 4, Colors.white.withValues(alpha: 0.2));
    star(Offset(w * 0.81, h * 0.67), 7, teal.withValues(alpha: 0.4));
    star(Offset(w * 0.07, h * 0.77), 4, gold.withValues(alpha: 0.3));
  }

  @override
  bool shouldRepaint(covariant _AppBgPainter old) => false;
}

/// أنيميشن التحميل: ٣ مربعات بإطار جوّه بعض. كل مربع بيبدأ صغير وشفاف،
/// بيكبر لـ١٠٠٪ ويلف ٩٠ درجة، وبعدين بيختفي. كل مربع متأخر ثلث المدة عن
/// اللي قبله، فالتتابع مستمر من غير ما يبان فاصل.
class DairaLoader extends StatefulWidget {
  final double size;
  final Color? color;
  const DairaLoader({super.key, this.size = 72, this.color});
  @override
  State<DairaLoader> createState() => _DairaLoaderState();
}

class _DairaLoaderState extends State<DairaLoader> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final col = widget.color ?? (dark ? Colors.white : const Color(0xFF14181F));
    return SizedBox(
      width: widget.size, height: widget.size,
      child: AnimatedBuilder(
        animation: c,
        builder: (_, __) => CustomPaint(painter: _LoaderPainter(c.value, col)),
      ),
    );
  }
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
      final op = (u < 0.12 ? u / 0.12 : (u > 0.6 ? (1 - (u - 0.6) / 0.4) : 1.0)).clamp(0.0, 1.0);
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
  bool shouldRepaint(covariant _LoaderPainter old) => old.t != t || old.color != color;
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

class _JellyPressState extends State<JellyPress> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  double _sx = 1, _sy = 1, _rot = 0;
  double _fromSx = 1, _fromSy = 1, _fromRot = 0;
  Offset _pull = Offset.zero;

  @override
  void dispose() { _c.dispose(); super.dispose(); }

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

  void _squish() { _c.stop(); setState(() { _sx = 1.06; _sy = 0.92; _rot = 0; }); }

  void _release() {
    _fromSx = _sx; _fromSy = _sy; _fromRot = _rot;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _squish(),
        onTapCancel: _release,
        onTapUp: (_) { _release(); widget.onTap?.call(); },
        onPanStart: (_) { _c.stop(); _pull = Offset.zero; },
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
  const JellyShell({super.key, required this.child, this.sx = 1, this.sy = 1, this.rot = 0});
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
  const AttachDrawer({super.key, required this.items, required this.onRemove, this.title = 'المرفقات'});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final line = (t.brightness == Brightness.dark ? Colors.white : Colors.black).withValues(alpha: 0.08);
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 0),
      decoration: BoxDecoration(
        color: t.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border.all(color: line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: kMint.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(9)),
              child: Text('${items.length}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kMintText)),
            ),
          ]),
          const SizedBox(height: 9),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < items.length; i++)
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(9, 6, 4, 6),
                decoration: BoxDecoration(
                  color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[i]['kind'] == 'img' ? Icons.image_outlined : Icons.picture_as_pdf_outlined, size: 15, color: t.hintColor),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text('${items[i]['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 12.5)),
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    onTap: () => onRemove(i),
                    customBorder: const CircleBorder(),
                    child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 14, color: t.hintColor)),
                  ),
                ]),
              ),
          ]),
        ]),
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
            border: edge ? Border.all(color: Colors.white.withValues(alpha: dark ? 0.10 : 0.45), width: 0.8) : null,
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
  const GlassTabItem({required this.icon, required this.activeIcon, required this.label, this.badge = 0});
}

/// نابض واحد بيتحرك بخطوات زمنية زي ما UIKit بتعمل: a = w2(target - x) - 2*zeta*w*v
class _SpringSim {
  double x;
  double v = 0;
  double target;
  double omega;
  double zeta;
  _SpringSim({required this.x, required this.omega, required this.zeta}) : target = x;
  bool get atRest => (x - target).abs() < 0.05 && v.abs() < 0.5;
  void jumpTo(double value) {
    x = value;
    target = value;
    v = 0;
  }
  void tick(double dt) {
    final a = omega * omega * (target - x) - 2 * zeta * omega * v;
    v += a * dt;
    x += v * dt;
  }
}

/// شريط تابات زجاجي عايم فوق المحتوى، منقول من UITabBar بتاع iOS 26.
/// كل رقم هنا مأخوذ من uikitTabBar.ts في مكتبة astryx (packages/lab/src/TabBar).
class GlassTabBar extends StatefulWidget {
  final List<GlassTabItem> items;
  final int index;
  final ValueChanged<int> onSelect;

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
  static const double badgeHeight = 18.333;
  static const double badgeFont = 12;
  static const double badgeOffsetX = 9;
  static const double badgeOffsetY = 2;

  /// المسافة المحجوزة تحت: ٦٢ ارتفاع + ٢١ هامش = ٨٣ (زي ملف الستوري).
  static const double totalHeight = 83;
  /// البادينج اللي محتوى الشاشة لازم يسيبها تحت عشان مفيش حاجة تستخبى ورا الشريط.
  static const double contentPad = 104;

  const GlassTabBar({super.key, required this.items, required this.index, required this.onSelect});

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> with TickerProviderStateMixin {
  // ---- نوابض من uikitTabBar.ts ----
  static const double _travelR = 0.40, _travelD = 0.85; // lensTravel
  static const double _trackR = 0.15, _trackD = 1.00; // lensTrack
  static const double _settleR = 0.50, _settleD = 1.00; // lensSettle
  static const double _liftR = 0.25, _liftD = 1.00; // lift
  static const double _flexPressR = 0.314, _flexPressD = 0.625; // flexPress
  static const double _flexReleaseR = 0.36, _flexReleaseD = 0.60; // flexRelease
  static const double _liftOutset = 8; // liftOutset
  static const double _liftMagnify = 1.16; // liftMagnification
  static const double _flexScale = 1.0488; // flexScale
  static const double _edgeDimension = 10.5; // lensEdgeDimension
  static const double _rubberC = 0.55; // مطاطية UIKit
  static const double _dragSlop = 4;

  static double _omega(double response) => 2 * math.pi / response;

  late final _SpringSim _lens = _SpringSim(x: 0, omega: _omega(_travelR), zeta: _travelD);
  late final _SpringSim _lift = _SpringSim(x: 0, omega: _omega(_liftR), zeta: _liftD);
  late final _SpringSim _flex = _SpringSim(x: 1, omega: _omega(_flexPressR), zeta: _flexPressD);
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
  int? _hover;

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
        : ((elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond).clamp(0.0, 1 / 30);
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
    _hover = _nearest(_downU!.clamp(0.0, _barW));
    _aim(_lens, _lensTarget(_downU!), _travelR, _travelD);
    _aim(_lift, 1, _liftR, _liftD);
    _aim(_flex, _flexScale, _flexPressR, _flexPressD);
  }

  void _drag(double dx) {
    final u = _uOf(dx);
    if (!_dragging && (u - _downU!).abs() > _dragSlop) _dragging = true;
    _hover = _nearest(u.clamp(0.0, _barW));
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
    _hover = null;
    _aim(_lens, _centreOf(idx), _settleR, _settleD);
    _aim(_lift, 0, _liftR, _liftD);
    _aim(_flex, 1, _flexReleaseR, _flexReleaseD);
    widget.onSelect(idx);
  }

  void _settleBack() {
    _hover = null;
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final n = widget.items.length;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    // ارتفاع محجوز ثابت عشان الشريط يفضل ملزوق في تحت الشاشة مهما حصل
    return SizedBox(
      height: GlassTabBar.totalHeight,
      child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(GlassTabBar.barInset, 0, GlassTabBar.barInset, GlassTabBar.barInset),
      child: LayoutBuilder(builder: (ctx, cons) {
        final maxW = cons.maxWidth;
        final natural = GlassTabBar.naturalBase + GlassTabBar.naturalPerTab * n;
        final barW = math.min(natural, maxW);
        final itemW = math.min(
          GlassTabBar.itemPerSlot * barW / (n == 0 ? 1 : n) + GlassTabBar.itemPerBar * barW + GlassTabBar.itemOffset,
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
            : List<double>.generate(n, (i) => first + (barW - 2 * first) * i / (n - 1));
        if (!_ready) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _lens.jumpTo(_centreOf(widget.index));
            setState(() => _ready = true);
          });
        }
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
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(GlassTabBar.barHeight / 2),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: dark ? 0.09 : 0.55),
                        borderRadius: BorderRadius.circular(GlassTabBar.barHeight / 2),
                        border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.10 : 0.65), width: 0.9),
                      ),
                      child: Builder(builder: (ctx2) {
                        final lift = _lift.x.clamp(0.0, 1.0);
                        final lensU = _ready ? _lens.x : _centreOf(widget.index);
                        final lw = itemW + 2 * _liftOutset * lift;
                        final lh = GlassTabBar.itemHeight + 2 * _liftOutset * lift;
                        final active = lift > 0.02 ? (_hover ?? widget.index) : widget.index;
                        final plate = PositionedDirectional(
                          start: lensU - lw / 2,
                          top: GlassTabBar.itemInset - _liftOutset * lift,
                          width: lw,
                          height: lh,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: (dark ? 0.10 : 0.42) + 0.06 * lift),
                                borderRadius: BorderRadius.circular(lh / 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.10 * lift),
                                    blurRadius: 16 * lift,
                                    offset: Offset(0, 4 * lift),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        final items = <Widget>[
                          for (var i = 0; i < n; i++)
                            PositionedDirectional(
                              start: _centres[i] - itemW / 2,
                              top: GlassTabBar.itemInset,
                              width: itemW,
                              height: GlassTabBar.itemHeight,
                              child: Semantics(
                                selected: i == widget.index,
                                button: true,
                                label: widget.items[i].label,
                                onTap: () => widget.onSelect(i),
                                child: Stack(clipBehavior: Clip.none, children: [
                                  PositionedDirectional(
                                    top: GlassTabBar.iconCenterY - GlassTabBar.iconSize / 2,
                                    start: 0,
                                    end: 0,
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 150),
                                        switchInCurve: Curves.easeOut,
                                        switchOutCurve: Curves.easeIn,
                                        child: Icon(
                                          i == active ? widget.items[i].activeIcon : widget.items[i].icon,
                                          key: ValueKey<bool>(i == active),
                                          size: GlassTabBar.iconSize * (i == active ? 1 + (_liftMagnify - 1) * lift : 1),
                                          color: i == active ? Colors.white : const Color(0xFF9AA3B2),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (widget.items[i].badge > 0)
                                    PositionedDirectional(
                                      top: GlassTabBar.badgeOffsetY,
                                      start: itemW / 2 + GlassTabBar.badgeOffsetX,
                                      child: Container(
                                        height: GlassTabBar.badgeHeight,
                                        constraints: const BoxConstraints(minWidth: GlassTabBar.badgeHeight),
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE2445C),
                                          borderRadius: BorderRadius.circular(GlassTabBar.badgeHeight / 2),
                                        ),
                                        child: Text('${widget.items[i].badge}',
                                            style: const TextStyle(fontSize: GlassTabBar.badgeFont, fontWeight: FontWeight.w500, color: Colors.white)),
                                      ),
                                    ),
                                  PositionedDirectional(
                                    top: GlassTabBar.labelTop,
                                    start: 0,
                                    end: 0,
                                    child: SizedBox(
                                      height: 12,
                                      child: AnimatedDefaultTextStyle(
                                        duration: const Duration(milliseconds: 150),
                                        style: DefaultTextStyle.of(context).style.copyWith(
                                          fontSize: GlassTabBar.labelSize,
                                          height: 12 / GlassTabBar.labelSize,
                                          color: i == active ? Colors.white : const Color(0xFF9AA3B2),
                                          fontWeight: i == active ? FontWeight.w600 : FontWeight.w500,
                                        ),
                                        child: Text(
                                          widget.items[i].label,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                        ];
                        return Stack(children: [plate, ...items]);
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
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
  const GlassMoreRow({super.key, required this.icon, required this.label, this.badge = 0, this.enabled = true, this.onTap});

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
          child: Row(children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontSize: 14.5, color: fg))),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFFE2445C), borderRadius: BorderRadius.circular(9)),
                child: Text('$badge', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left, size: 18, color: fg ?? Theme.of(context).hintColor),
          ]),
        ),
      ),
    );
  }
}
