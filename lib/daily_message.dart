import 'dart:convert';

import 'package:flutter/services.dart';

class DailyMessage {
  const DailyMessage(this.text, {this.surah, this.verse});
  final String text;
  final String? surah;
  final int? verse;

  factory DailyMessage.fromJson(Map<String, dynamic> map) => DailyMessage(
    map['text'] as String,
    surah: map['surah'] as String?,
    verse: map['verse'] as int?,
  );
}

/// آية اليوم: القايمة المختارة في assets/daily_verses.json، والنص الكامل من
/// assets/quran.json. النص بيتقرا من مصحف واحد، مفيش آية مكتوبة بإيد هنا.
class DailyMessages {
  DailyMessages(this.items);
  final List<DailyMessage> items;

  /// بداية العد. التاريخ المحلي للجهاز هو اللي بيحدد اليوم، والحساب على
  /// التاريخ المجرد (سنة/شهر/يوم) عشان تغيير التوقيت الصيفي ما يلخبطش العد.
  static final _epoch = DateTime.utc(2026, 12, 12);

  static Future<DailyMessages>? _loaded;

  static Future<DailyMessages> load() => _loaded ??= () async {
    final quran = (jsonDecode(await rootBundle.loadString('assets/quran.json')) as List)
        .cast<Map<String, dynamic>>();
    final refs = (jsonDecode(await rootBundle.loadString('assets/daily_verses.json')) as List)
        .cast<Map<String, dynamic>>();
    final byKey = <String, Map<String, dynamic>>{
      for (final v in quran) '${v['surah_number']}:${v['verse']}': v,
    };
    final items = <DailyMessage>[];
    for (final r in refs) {
      final key = '${r['surah_number']}:${r['verse']}';
      final v = byKey[key];
      if (v == null) throw StateError('آية مش موجودة في النص: $key');
      items.add(DailyMessage(
        v['text'] as String,
        surah: v['surah'] as String,
        verse: v['verse'] as int,
      ));
    }
    return DailyMessages(List.unmodifiable(items));
  }();

  int dayNumber(DateTime at) {
    final local = at.toLocal();
    return DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).difference(_epoch).inDays;
  }

  DailyMessage? at(DateTime at) => items.isEmpty
      ? null
      : items[dayNumber(at).clamp(0, 1 << 30) % items.length];

  Duration untilNextDay(DateTime at) {
    final local = at.toLocal();
    return DateTime(
      local.year,
      local.month,
      local.day + 1,
    ).difference(local);
  }
}
