import 'package:app/daily_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Cairo date determines message, including midnight and daylight saving',
    () {
      final deck = DailyMessages(
        List.generate(5000, (i) => DailyMessage('$i')),
      );
      final before = DateTime.utc(2026, 12, 12, 21, 59, 59);
      final after = DateTime.utc(2026, 12, 12, 22);
      expect(deck.at(before)?.text, '0');
      expect(deck.at(after)?.text, '1');
      expect(deck.untilNextDay(before), const Duration(seconds: 1));
      final summer = DateTime.utc(2027, 7, 1, 20, 59, 59);
      expect(deck.untilNextDay(summer), const Duration(seconds: 1));
      final start = DateTime.utc(2026, 12, 12, 12);
      final days = List.generate(
        5000,
        (i) => deck.at(start.add(Duration(days: i)))?.text,
      );
      expect(days.toSet(), hasLength(5000));
      expect(deck.at(start.add(const Duration(days: 5000)))?.text, '0');
    },
  );
}
