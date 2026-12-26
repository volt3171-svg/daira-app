// Design preview only: renders the points store mockups at 360dp.
// Run: flutter test test/store_preview.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app/glass_theme.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const gold = Color(0xFFC9A063);
const ink = Color(0xFFF4FBF7);
const muted = Color(0xFF9AA6B2);

String _n(int v) {
  final digits = '$v';
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write('\u066C');
    b.write(digits[i]);
  }
  return arNum(b.toString());
}

TextStyle _t(double size, {FontWeight w = FontWeight.w500, Color c = ink, double h = 1.35}) =>
    TextStyle(fontFamily: kAppFont, fontSize: size, fontWeight: w, color: c, height: h);

TextStyle _head(double size, {Color c = ink}) =>
    TextStyle(fontFamily: kHeadFont, fontSize: size, fontWeight: FontWeight.w700, color: c, height: 1.2);

class Screen extends StatelessWidget {
  final Widget child;
  const Screen({super.key, required this.child});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: harnessTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: GlassBackground(
              child: Scaffold(backgroundColor: Colors.transparent, body: SafeArea(child: child)),
            ),
          ),
        ),
      );
}

Widget _balancePill(int n, {bool live = false}) => GlassCard(
      radius: 99,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.stars_rounded, size: 15, color: kSlateText),
        const SizedBox(width: 5),
        Text(_n(n), style: _t(13, w: FontWeight.w700)),
        const SizedBox(width: 3),
        Text('نقطة', style: _t(11, c: muted)),
        if (live) ...[
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: kSlate.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
            child: Text('×٢', style: _t(11, w: FontWeight.w700, c: kSlateText)),
          ),
        ],
      ]),
    );

Widget _backRow(String title, {Widget? trailing}) => Row(children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(99)),
        child: const Icon(Icons.arrow_forward_rounded, size: 18, color: ink),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: _head(19))),
      if (trailing != null) trailing,
    ]);

Widget _earnRow(IconData icon, String title, String sub, String pts, {bool doubled = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: kSlate.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: kSlateText),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _t(12.5, w: FontWeight.w700)),
            Text(sub, style: _t(11, c: muted)),
          ]),
        ),
        if (doubled) ...[
          Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: kSlate.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
            child: Text('×٢', style: _t(10.5, w: FontWeight.w700, c: kSlateText)),
          ),
        ],
        Text(pts, style: _t(12.5, w: FontWeight.w700, c: kSlateText)),
      ]),
    );

Widget _plusRow({required int have, required int price, bool ring = false}) {
  final p = (have / price).clamp(0.0, 1.0);
  return GlassCard(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 46,
        height: 46,
        child: Stack(alignment: Alignment.center, children: [
          if (ring)
            SizedBox(
              width: 46,
              height: 46,
              child: CircularProgressIndicator(
                value: p,
                strokeWidth: 3,
                color: gold,
                backgroundColor: Colors.white.withValues(alpha: .08),
              ),
            ),
          const Icon(Icons.workspace_premium_rounded, size: 22, color: gold),
        ]),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('بلس شهر', style: _t(14, w: FontWeight.w700)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
              child: Text('٣٠ يوم', style: _t(10, w: FontWeight.w700, c: gold)),
            ),
          ]),
          const SizedBox(height: 3),
          Text('رسايل أكتر للمساعد، والباقي كله زي ما هو', style: _t(11, c: muted)),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: p,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .07),
              color: gold,
            ),
          ),
          const SizedBox(height: 5),
          Text('${_n(have)} من ${_n(price)} نقطة · فاضل ${_n(price - have)}',
              style: _t(10.5, c: muted)),
        ]),
      ),
    ]),
  );
}

Widget _cta(String label, {bool ghost = false, bool enabled = true}) => Container(
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ghost ? Colors.transparent : (enabled ? kSlate : Colors.white.withValues(alpha: .07)),
        borderRadius: BorderRadius.circular(99),
        border: ghost ? Border.all(color: Colors.white.withValues(alpha: .14)) : null,
      ),
      child: Text(label,
          style: _t(13.5, w: FontWeight.w700, c: ghost ? ink : (enabled ? const Color(0xFF06120D) : muted))),
    );

const plusPrice = 4900;
const proPrice = 12900;
const plusSub = 'رسايل أكتر للمساعد، والباقي كله زي ما هو';
const proSub = 'كل حاجة في بلس + رسايل من غير حد يومي + ملفات أكبر + شارة Pro + أولوية في المذاكرة';

Widget _tag(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
      child: Text(label, style: _t(10, w: FontWeight.w700, c: color)),
    );

Widget _productCard({required String name, required String sub, required int price, required int have,
    required bool pro, required bool gradient, required bool ring}) {
  final p = (have / price).clamp(0.0, 1.0);
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      color: gradient ? null : Colors.white.withValues(alpha: .045),
      gradient: gradient
          ? LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [gold.withValues(alpha: .20), Colors.white.withValues(alpha: .04)],
            )
          : null,
      border: Border.all(color: pro ? gold.withValues(alpha: .55) : gold.withValues(alpha: .30)),
    ),
    padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        if (ring)
          SizedBox(
            width: 42,
            height: 42,
            child: CustomPaint(
              painter: _Gauge(p, stroke: 3),
              child: Center(
                child: Icon(pro ? Icons.workspace_premium_rounded : Icons.stars_rounded, size: 18, color: gold),
              ),
            ),
          )
        else
          SizedBox(
            width: 42,
            height: 42,
            child: Center(
              child: Icon(pro ? Icons.workspace_premium_rounded : Icons.stars_rounded, size: 24, color: gold),
            ),
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(name, style: _t(14.5, w: FontWeight.w700)),
              const SizedBox(width: 6),
              _tag('٣٠ يوم', gold),
              if (pro) ...[const SizedBox(width: 5), _tag('الأقوى', kSlateText)],
            ]),
            const SizedBox(height: 2),
            Text(sub, style: _t(10.5, c: muted), maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
        const SizedBox(width: 8),
        Text(_n(price), style: _head(15, c: gold)),
        const SizedBox(width: 3),
        Text('نقطة', style: _t(10, c: muted)),
      ]),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: p,
          minHeight: 5,
          backgroundColor: Colors.white.withValues(alpha: .07),
          color: gold,
        ),
      ),
      const SizedBox(height: 5),
      Text('${_n(have)} من ${_n(price)} نقطة · فاضل ${_n(price - have)}', style: _t(10.5, c: muted)),
      const SizedBox(height: 10),
      _cta('اشتري ${pro ? 'برو' : 'بلس'} بـ${_n(price)} نقطة', enabled: have >= price),
    ]),
  );
}

Widget storeA() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
      _backRow('المتجر', trailing: _balancePill(1240)),
      const SizedBox(height: 16),
      _productCard(name: 'بلس شهر', sub: plusSub, price: plusPrice, have: 1240, pro: false, gradient: true, ring: false),
      const SizedBox(height: 12),
      _productCard(name: 'برو شهر', sub: proSub, price: proPrice, have: 1240, pro: true, gradient: false, ring: false),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 6),
        child: Text('إزاي تكسب نقاط', style: _head(14)),
      ),
      GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        child: Column(children: [
          _earnRow(Icons.wb_sunny_outlined, 'أول فتحة في اليوم', 'مرة واحدة كل يوم', '+١٠'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.timer_outlined, 'كل ١٠ دقايق استخدام', 'استخدام فعلي للتطبيق', '+٥'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.forum_outlined, 'كل رسالة أو تفاعل', 'في الشات والمجموعات', '+٢'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.menu_book_rounded, 'وقت المذاكرة', 'غرفة المذاكرة بتضاعف كل حاجة', '', doubled: true),
        ]),
      ),
    ]);

class _Gauge extends CustomPainter {
  const _Gauge(this.value, {this.stroke = 5});
  final double value;
  final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 3;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -1.5708,
      6.2832,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .09)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -1.5708,
      6.2832 * value.clamp(0, 1),
      false,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _Gauge old) => old.value != value;
}

Widget storeB() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
      _backRow('المتجر'),
      const SizedBox(height: 14),
      GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(children: [
          SizedBox(
            width: 88,
            height: 88,
            child: CustomPaint(
              painter: _Gauge(1240 / plusPrice),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_n(1240), style: _head(19)),
                  Text('نقطة', style: _t(9.5, c: muted)),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('رصيدك', style: _t(11.5, c: muted)),
              const SizedBox(height: 3),
              Text('فاضل ${_n(plusPrice - 1240)} نقطة على بلس', style: _t(13, w: FontWeight.w700)),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: kSlate.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: kSlate.withValues(alpha: .35)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: kSlateText, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text('×٢ شغال دلوقتي · المذاكرة', style: _t(10, w: FontWeight.w700, c: kSlateText)),
                ]),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      _productCard(name: 'بلس شهر', sub: plusSub, price: plusPrice, have: 1240, pro: false, gradient: true, ring: true),
      const SizedBox(height: 10),
      _productCard(name: 'برو شهر', sub: proSub, price: proPrice, have: 1240, pro: true, gradient: false, ring: true),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 6),
        child: Text('النقاط بتيجي منين', style: _head(14)),
      ),
      Row(children: [
        for (final item in [
          ('١٠', 'أول فتحة'),
          ('٥', 'كل ١٠ دقايق'),
          ('٢', 'كل تفاعل'),
        ])
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Column(children: [
                Text('+${item.$1}', style: _head(16, c: kSlateText)),
                const SizedBox(height: 2),
                Text(item.$2, style: _t(10.5, c: muted)),
              ]),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        child: Row(children: [
          const Icon(Icons.menu_book_rounded, size: 17, color: kSlateText),
          const SizedBox(width: 9),
          Expanded(child: Text('وقت المذاكرة في الغرفة كل نقطة بتتضاعف', style: _t(11.5, c: muted))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: kSlate, borderRadius: BorderRadius.circular(99)),
            child: Text('×٢', style: _t(11.5, w: FontWeight.w800, c: const Color(0xFF06120D))),
          ),
        ]),
      ),
    ]);

Widget balanceDetail() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
      _backRow('نقاطك', trailing: _balancePill(1240, live: true)),
      const SizedBox(height: 16),
      GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(_n(1240), style: _head(40)),
            const SizedBox(width: 5),
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('نقطة', style: _t(12, c: muted))),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
            decoration: BoxDecoration(
              color: kSlate.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kSlate.withValues(alpha: .30)),
            ),
            child: Row(children: [
              const Icon(Icons.menu_book_rounded, size: 17, color: kSlateText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('المضاعفة شغالة دلوقتي', style: _t(12, w: FontWeight.w700, c: kSlateText)),
                  Text('انت في غرفة المذاكرة — كل نقطة بتتضاعف ×٢', style: _t(10.5, c: muted)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: kSlate, borderRadius: BorderRadius.circular(99)),
                child: Text('×٢', style: _t(12, w: FontWeight.w800, c: const Color(0xFF06120D))),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Text('كسبت النهارده', style: _t(11, c: muted)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _miniStat('٤٦', 'نقطة النهارده')),
            const SizedBox(width: 8),
            Expanded(child: _miniStat('٩٢', 'بالمضاعفة')),
            const SizedBox(width: 8),
            Expanded(child: _miniStat('١٣', 'يوم متواصل')),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(children: [
          _earnRow(Icons.wb_sunny_outlined, 'أول فتحة في اليوم', 'النهارده +١٠', '+١٠'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.timer_outlined, 'كل ١٠ دقايق استخدام', '٤ مرات النهارده', '+٢٠'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.forum_outlined, 'رسايل وتفاعل', '٨ تفاعلات النهارده', '+١٦'),
          Divider(height: 1, color: Colors.white.withValues(alpha: .06)),
          _earnRow(Icons.menu_book_rounded, 'مضاعفة المذاكرة', '٤٥ دقيقة في الغرفة', '', doubled: true),
        ]),
      ),
    ]);

Widget _miniStat(String v, String label) => Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        Text(v, style: _head(17)),
        const SizedBox(height: 2),
        Text(label, style: _t(9.5, c: muted), textAlign: TextAlign.center),
      ]),
    );

Widget confirmSheet({
  required int have,
  required String name,
  required String sub,
  required int price,
  required bool pro,
  bool short = false,
}) {
  final after = have - price;
  final enough = after >= 0;
  return Stack(children: [
    // الخلفية المظللة + المتجر ورا الشيت
    Positioned.fill(
      child: Opacity(
        opacity: .45,
        child: IgnorePointer(child: storeB()),
      ),
    ),
    Positioned.fill(child: ColoredBox(color: const Color(0xFF070B0D).withValues(alpha: .72))),
    Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF121722),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
            ),
          ),
          Text('تأكيد الشراء', style: _head(17)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gold.withValues(alpha: .28)),
            ),
            child: Row(children: [
              Icon(pro ? Icons.workspace_premium_rounded : Icons.stars_rounded, size: 22, color: gold),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(name, style: _t(13.5, w: FontWeight.w700)),
                    if (pro) ...[const SizedBox(width: 5), _tag('الأقوى', kSlateText)],
                  ]),
                  Text('٣٠ يوم · $sub', style: _t(10.5, c: muted), maxLines: 2, overflow: TextOverflow.ellipsis),
                ]),
              ),
              Text('${_n(price)} نقطة', style: _t(13, w: FontWeight.w700, c: gold)),
            ]),
          ),
          const SizedBox(height: 12),
          _kv('رصيدك دلوقتي', '${_n(have)} نقطة'),
          const SizedBox(height: 6),
          _kv('بعد الشراء', enough ? '${_n(after)} نقطة' : 'مش كفاية', danger: !enough),
          const SizedBox(height: 12),
          if (!enough)
            Container(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
              decoration: BoxDecoration(
                color: kDanger.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kDanger.withValues(alpha: .35)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: kDanger),
                const SizedBox(width: 8),
                Expanded(child: Text('ناقصك ${_n(price - have)} نقطة. كمّل استخدامك وارجع.',
                    style: _t(11, c: ink))),
              ]),
            ),
          if (!short) ...[
            const SizedBox(height: 10),
            Text('الاشتراك مش بيتجدد لوحده، وبينتهي بعد ٣٠ يوم.', style: _t(10.5, c: muted)),
          ],
          const SizedBox(height: 14),
          _cta(enough ? 'اشتري بـ${_n(price)} نقطة' : 'مش كفاية', enabled: enough),
          const SizedBox(height: 8),
          _cta('إلغاء', ghost: true),
        ]),
      ),
    ),
  ]);
}

Widget _kv(String k, String v, {bool danger = false}) => Row(
      children: [
        Text(k, style: _t(11.5, c: muted)),
        const Spacer(),
        Text(v, style: _t(12, w: FontWeight.w700, c: danger ? kDanger : ink)),
      ],
    );

Future<void> _shoot(WidgetTester t, String path) => t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });

void main() {
  testWidgets('render the points store mockups at 360dp', (t) async {
    await loadPreviewFonts();
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final shots = <String, Widget>{
      '1': Screen(child: storeA()),
      '2': Screen(child: storeB()),
      '3': Screen(child: balanceDetail()),
      '4': Screen(
        child: confirmSheet(
          have: 5240,
          name: 'بلس شهر',
          sub: plusSub,
          price: plusPrice,
          pro: false,
        ),
      ),
      '5': Screen(
        child: confirmSheet(
          have: 1240,
          name: 'بلس شهر',
          sub: plusSub,
          price: plusPrice,
          pro: false,
        ),
      ),
      '6': Screen(
        child: confirmSheet(
          have: 14500,
          name: 'برو شهر',
          sub: proSub,
          price: proPrice,
          pro: true,
        ),
      ),
    };
    for (final e in shots.entries) {
      await t.pumpWidget(e.value);
      await t.pumpAndSettle();
      await _shoot(t, '/tmp/daira-store-${e.key}.png');
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
