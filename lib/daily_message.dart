import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:timezone/data/latest.dart' as tzdb;
import 'package:timezone/timezone.dart' as tz;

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

class DailyMessages {
  DailyMessages(this.items);
  final List<DailyMessage> items;
  static final _cairo = (() {
    tzdb.initializeTimeZones();
    return tz.getLocation('Africa/Cairo');
  })();
  static final _epoch = DateTime.utc(2026, 12, 12);

  static Future<DailyMessages>? _loaded;
  static Future<DailyMessages> load() => _loaded ??= () async {
    final content = await rootBundle.loadString('assets/daily_messages.json');
    return DailyMessages(
      (jsonDecode(content) as List)
          .map((item) => DailyMessage.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }();

  int dayNumber(DateTime at) {
    final cairo = tz.TZDateTime.from(at, _cairo);
    return DateTime.utc(
      cairo.year,
      cairo.month,
      cairo.day,
    ).difference(_epoch).inDays;
  }

  DailyMessage? at(DateTime at) => items.isEmpty
      ? null
      : items[dayNumber(at).clamp(0, 1 << 30) % items.length];

  Duration untilNextDay(DateTime at) {
    final cairo = tz.TZDateTime.from(at, _cairo);
    return tz.TZDateTime(
      _cairo,
      cairo.year,
      cairo.month,
      cairo.day + 1,
    ).difference(cairo);
  }
}
