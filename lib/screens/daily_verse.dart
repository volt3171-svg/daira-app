import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../daily_message.dart';
import '../widgets.dart';

/// خط المصحف (Amiri Quran) — مسجّل في pubspec، ومستخدم للآية بس.
const String kQuranFont = 'AmiriQuran';

class DailyVerseLine extends StatefulWidget {
  const DailyVerseLine({
    super.key,
    this.clock,
    this.deck,
  });
  final DailyMessages? deck;
  final DateTime Function()? clock;

  @override
  State<DailyVerseLine> createState() => _DailyVerseLineState();
}

class _DailyVerseLineState extends State<DailyVerseLine>
    with WidgetsBindingObserver {
  DailyMessages? _deck;
  DailyMessage? _verse;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.deck != null) {
      _deck = widget.deck;
      _refresh();
      return;
    }
    DailyMessages.load()
        .then((deck) {
          if (!mounted) return;
          _deck = deck;
          _refresh();
        })
        .catchError((Object _) {});
  }

  void _refresh() {
    _midnight?.cancel();
    final deck = _deck;
    if (deck == null) return;
    final now = widget.clock?.call() ?? DateTime.now();
    final verse = deck.at(now);
    if (verse != _verse) setState(() => _verse = verse);
    _midnight = Timer(
      deck.untilNextDay(now) + const Duration(milliseconds: 25),
      _refresh,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  Future<void> _showSource(DailyMessage verse) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                verse.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: kQuranFont,
                  fontFamilyFallback: ['Noto Sans Arabic'],
                  fontSize: 21,
                  height: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'سورة ${verse.surah}، آية ${arNum(verse.verse ?? 0)}',
                textDirection: TextDirection.rtl,
              ),
              TextButton(
                onPressed: () => launchUrl(
                  Uri.https('tanzil.net', '/download/'),
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Tanzil Project'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final verse = _verse;
    final color = Theme.of(context).hintColor;
    if (verse == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => _showSource(verse),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DecoratedVerse(verse: verse),
              const SizedBox(height: 10),
              Text(
                'سورة ${verse.surah} · آية ${arNum(verse.verse!)}',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 12.5, color: color, height: 1.4, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecoratedVerse extends StatelessWidget {
  const _DecoratedVerse({required this.verse});
  final DailyMessage verse;
  static const gold = Color(0xFFC8A464);

  /// أكبر حجم خط يخلي الآية في ٤ سطور على الأكثر، من غير ما يتقص منها حرف.
  /// ٢٠ هو السقف، و١٣ هو الأرض، والآية الطويلة أوي بتاخد سطور أكتر بس تفضل كاملة.
  static double fitFontSize(String text, double width, {int maxLines = 4}) {
    for (double s = 20; s >= 13; s -= 0.5) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: kQuranFont, fontSize: s, height: 2.05),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        maxLines: 40,
      )..layout(maxWidth: width);
      final lines = tp.computeLineMetrics().length;
      tp.dispose();
      if (lines <= maxLines) return s;
    }
    return 13;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: CustomPaint(size: Size(104, 13), painter: _DividerGold()),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final size = fitFontSize(verse.text, c.maxWidth);
            return Text(
              verse.text,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kQuranFont,
                fontFamilyFallback: const ['Noto Sans Arabic'],
                fontSize: size,
                height: 2.05,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DividerGold extends CustomPainter {
  const _DividerGold();

  Path flower(Offset c, double outer, double inner) {
    final p = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 - math.pi / 2;
      final r = i.isEven ? outer : inner;
      final x = c.dx + math.cos(a) * r;
      final y = c.dy + math.sin(a) * r;
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const gold = _DecoratedVerse.gold;
    final center = size.center(Offset.zero);
    final fade = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.transparent, gold, Colors.transparent],
        stops: [0, .5, 1],
      ).createShader(Offset.zero & size)
      ..strokeWidth = .8;
    canvas.drawLine(
      Offset(0, center.dy),
      Offset(center.dx - 9, center.dy),
      fade,
    );
    canvas.drawLine(
      Offset(center.dx + 9, center.dy),
      Offset(size.width, center.dy),
      fade,
    );
    canvas.drawPath(
      flower(center, 5, 2.7),
      Paint()
        ..color = gold
        ..strokeWidth = .8
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(center, 1, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(covariant _DividerGold oldDelegate) => false;
}
