import 'package:app/daily_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('تاريخ الجهاز المحلي هو اللي بيحدد آية اليوم', () {
    final deck = DailyMessages(List.generate(5000, (i) => DailyMessage('$i')));

    final before = DateTime(2026, 12, 12, 23, 59, 59);
    final after = DateTime(2026, 12, 13);
    expect(deck.at(before)?.text, '0');
    expect(deck.at(after)?.text, '1');
    expect(deck.untilNextDay(before), const Duration(seconds: 1));

    expect(deck.at(DateTime(2026, 12, 13, 0, 0, 1))?.text, '1');
    expect(deck.at(DateTime(2026, 12, 13, 13, 30))?.text, '1');
    expect(deck.at(DateTime(2026, 12, 13, 23, 59))?.text, '1');

    final start = DateTime(2026, 12, 12, 12);
    final days = List.generate(5000, (i) => deck.at(start.add(Duration(days: i)))?.text);
    expect(days.toSet(), hasLength(5000));
    expect(deck.at(start.add(const Duration(days: 5000)))?.text, '0');

    final short = DailyMessages(List.generate(90, (i) => DailyMessage('$i')));
    expect(short.at(DateTime(2026, 12, 12))?.text, '0');
    expect(short.at(DateTime(2026, 12, 12).add(const Duration(days: 90)))?.text, '0');
    expect(short.at(DateTime(2026, 12, 12).add(const Duration(days: 91)))?.text, '1');
  });
}
