import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '_harness.dart';

const double kVerseWidth = 278;
const TextStyle kVerseStyle = TextStyle(
  fontFamily: 'Noto Sans Arabic',
  fontSize: 14,
  height: 1.75,
);

int linesFor(String text, double maxWidth, {double scale = 1}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: kVerseStyle),
    textDirection: TextDirection.rtl,
    textScaler: TextScaler.linear(scale),
  )..layout(maxWidth: maxWidth);
  final n = tp.computeLineMetrics().length;
  tp.dispose();
  return n;
}

void main() {
  testWidgets('measure every Quran verse at 360dp', (t) async {
    // Tool, not a gate: it needs the Tanzil dump prepared by
    // content/daily/build_pool.py's docstring. Skips when that is absent.
    if (!File('/tmp/all-verses.json').existsSync()) return;
    await loadPreviewFonts();
    final all = (jsonDecode(File('/tmp/all-verses.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    final out = <Map<String, Object>>[];
    for (final v in all) {
      final text = v['text'] as String;
      final lines = linesFor(text, kVerseWidth);
      out.add({
        'surah_number': v['surah_number'] as int,
        'verse': v['verse'] as int,
        'surah': v['surah'] as String,
        'lines': lines,
        'lines115': linesFor(text, kVerseWidth, scale: 1.15),
        'text': text,
      });
    }
    File('/tmp/all-fit.json').writeAsStringSync(jsonEncode(out), encoding: utf8);
    final fit = out.where((r) => (r['lines'] as int) <= 2).length;
    // ignore: avoid_print
    print('total ${out.length} fit2 $fit');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
