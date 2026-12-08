import 'package:flutter_test/flutter_test.dart';
import 'package:app/api.dart';

void main() {
  test('العربون مبلغ ثابت', () {
    expect(depositFor({'deposit_kind': 'fixed', 'deposit_fixed': 50}, 250), 50);
  });
  test('العربون نسبة بتقريب لفوق', () {
    expect(depositFor({'deposit_kind': 'percent', 'deposit_percent': 25}, 250), 63);
    expect(depositFor({'deposit_kind': 'percent', 'deposit_percent': 10}, 90), 9);
  });
  test('مفيش عربون', () {
    expect(depositFor({'deposit_kind': 'none'}, 250), isNull);
    expect(depositFor(null, 250), isNull);
  });
}
