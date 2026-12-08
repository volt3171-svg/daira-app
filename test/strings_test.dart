import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/strings.dart';

void main() {
  test('every literal string key used in lib exists in the Arabic and English maps', () {
    final re = RegExp(r"""\b(?:t|tr|T|TP)\(\s*(?:lang\s*,\s*)?'([A-Za-z0-9_]+)'""");
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('strings.dart')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        used.add(m.group(1)!);
      }
    }
    final missAr = used.where((k) => !hasKey('ar', k)).toList()..sort();
    final missEn = used.where((k) => !hasKey('en', k)).toList()..sort();
    expect(missAr, isEmpty, reason: 'missing in Arabic: $missAr');
    expect(missEn, isEmpty, reason: 'missing in English: $missEn');
  });

  test('every key built at runtime (prefix + value from the database) exists', () {
    const families = {
      'pos_': ['gk', 'def', 'mid', 'att'],
      'sk_': ['any', 'beginner', 'intermediate', 'advanced'],
      'vis_': ['public', 'friends', 'invite'],
      'req_': ['pending', 'accepted', 'declined'],
      'est_': ['approved', 'rejected', 'pending'],
      'ev_': ['tournament', 'study', 'meetup'],
      'reg_': ['registered', 'waitlisted', 'cancelled', 'attended', 'no_show', 'pending', 'declined'],
      'price_': ['free', 'cheap', 'mid', 'high'],
      'noise_': ['quiet', 'moderate', 'lively'],
      'fac_': ['lighting', 'showers', 'parking'],
      'b_': ['pending', 'confirmed', 'completed', 'cancelled'],
      'd': ['1', '2', '3', '4', '5', '6', '7'],
    };
    final missing = <String>[];
    families.forEach((prefix, values) {
      for (final v in values) {
        final k = '$prefix$v';
        if (!hasKey('ar', k)) missing.add('ar:$k');
        if (!hasKey('en', k)) missing.add('en:$k');
      }
    });
    for (final k in ['ai_suggest1', 'ai_suggest2', 'ai_suggest3', 'area', 'university', 'interest', 'all']) {
      if (!hasKey('ar', k)) missing.add('ar:$k');
      if (!hasKey('en', k)) missing.add('en:$k');
    }
    expect(missing, isEmpty, reason: 'missing runtime keys: $missing');
  });

  test('Arabic and English maps have exactly the same keys', () {
    final src = File('lib/strings.dart').readAsStringSync();
    final enAt = src.indexOf('const _en');
    final key = RegExp(r"^  '([A-Za-z0-9_]+)':", multiLine: true);
    final ar = key.allMatches(src.substring(0, enAt)).map((m) => m.group(1)!).toSet();
    final en = key.allMatches(src.substring(enAt)).map((m) => m.group(1)!).toSet();
    expect(ar.difference(en).toList()..sort(), isEmpty, reason: 'in Arabic only');
    expect(en.difference(ar).toList()..sort(), isEmpty, reason: 'in English only');
  });
}
