import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/api.dart';
import 'package:app/strings.dart';
import 'package:app/screens/welcome.dart';

void main() {
  testWidgets('switching language rebuilds a screen in the other language', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState();
    s.prefs = await SharedPreferences.getInstance();
    s.setLang('ar');
    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: s,
      child: Consumer<AppState>(
        builder: (_, st, __) => MaterialApp(
          locale: Locale(st.lang),
          home: const WelcomeScreen(),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text(tr('ar', 'lets_start')), findsWidgets);
    expect(find.text(tr('en', 'lets_start')), findsNothing);

    s.setLang('en');
    await tester.pump();
    await tester.pump();
    expect(find.text(tr('en', 'lets_start')), findsWidgets);
    expect(find.text(tr('ar', 'lets_start')), findsNothing);
    expect(tr('en', 'lets_start'), isNot(tr('ar', 'lets_start')));
  });
}
