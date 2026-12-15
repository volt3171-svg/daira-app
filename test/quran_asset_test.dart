import 'dart:convert';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// عدد آيات كل سورة في المصحف، من ١ لـ ١١٤. أي فرق هنا يوقف البيلد.
const List<int> surahAyahCounts = [
  7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
  111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
  54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
  49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44,
  28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30,
  20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4,
  5, 6,
];

/// كارت الآية اليوم: نفس المقاس المستخدم في التطبيق (١٤، ارتفاع ١.٧٥)،
/// وعرض عمود الآية جوه الهيدر على شاشة ٣٦٠.
const double kVerseColumnWidth = 278;

int verseLines(String text) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(fontFamily: 'Noto Sans Arabic', fontSize: 14, height: 1.75),
    ),
    textDirection: TextDirection.rtl,
    maxLines: 40,
  )..layout(maxWidth: kVerseColumnWidth);
  final n = tp.computeLineMetrics().length;
  tp.dispose();
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('نص القرآن كامل: ١١٤ سورة و٦٢٣٦ آية بعدد آيات كل سورة', () async {
    final quran = (jsonDecode(await rootBundle.loadString('assets/quran.json')) as List)
        .cast<Map<String, dynamic>>();
    expect(quran.length, 6236, reason: 'إجمالي الآيات');

    final perSurah = <int, int>{};
    for (final v in quran) {
      final s = v['surah_number'] as int;
      perSurah[s] = (perSurah[s] ?? 0) + 1;
      expect((v['text'] as String).trim(), isNotEmpty, reason: 'آية فاضية في $s');
    }
    expect(perSurah.length, 114, reason: 'عدد السور');
    for (var i = 1; i <= 114; i++) {
      expect(perSurah[i], surahAyahCounts[i - 1], reason: 'سورة رقم $i');
    }
  });

  test('قايمة الآية اليومية: ٩٠ آية، كلها موجودة، ومن غير تكرار', () async {
    final refs = (jsonDecode(await rootBundle.loadString('assets/daily_verses.json')) as List)
        .cast<Map<String, dynamic>>();
    final quran = (jsonDecode(await rootBundle.loadString('assets/quran.json')) as List)
        .cast<Map<String, dynamic>>();
    final byKey = <String, Map<String, dynamic>>{
      for (final v in quran) '${v['surah_number']}:${v['verse']}': v,
    };

    expect(refs.length, 90, reason: 'طول القايمة');
    final seen = <String>{};
    for (final r in refs) {
      final key = '${r['surah_number']}:${r['verse']}';
      expect(seen.add(key), isTrue, reason: 'مكرر: $key');
      final v = byKey[key];
      expect(v, isNotNull, reason: 'مش موجود في النص: $key');
      expect((v!['text'] as String).trim(), isNotEmpty, reason: 'نص فاضي: $key');
      expect((v['surah'] as String).trim(), isNotEmpty, reason: 'اسم سورة فاضي: $key');
    }
  });

  test('كل آية في القايمة بتاخد سطرين على الأكثر في الكارت الحالي', () async {
    final loader = FontLoader('Noto Sans Arabic');
    loader.addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync())));
    await loader.load();
    final refs = (jsonDecode(await rootBundle.loadString('assets/daily_verses.json')) as List)
        .cast<Map<String, dynamic>>();
    final quran = (jsonDecode(await rootBundle.loadString('assets/quran.json')) as List)
        .cast<Map<String, dynamic>>();
    final byKey = <String, Map<String, dynamic>>{
      for (final v in quran) '${v['surah_number']}:${v['verse']}': v,
    };
    final over = <String>[];
    for (final r in refs) {
      final v = byKey['${r['surah_number']}:${r['verse']}']!;
      final n = verseLines(v['text'] as String);
      if (n > 2) over.add('${v['surah']} ${v['verse']}: $n');
    }
    expect(over, isEmpty, reason: 'آيات أطول من سطرين: ${over.join(', ')}');
  });
}
