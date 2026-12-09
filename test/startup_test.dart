import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/main.dart';
import 'package:app/widgets.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('startup reaches a first frame with no exception', (tester) async {
    final st = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(value: st, child: const LammetnaApp()),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(MaterialApp), findsOneWidget);
    // البوابة: قبل ما يخلص init بنعرض سبينر، مش شاشة بيضا ولا كراش.
    expect(find.byType(DairaLoader), findsOneWidget);
  });

  test('init finishes and marks ready without Supabase configured', () async {
    final st = AppState();
    await st.init();
    expect(st.ready, isTrue);
  });

  test('appearance is saved and read back per account', () async {
    final a = AppState();
    await a.init();
    a.setAppearance(0);
    final b = AppState();
    await b.init();
    expect(b.appearance, 0);
  });
}
